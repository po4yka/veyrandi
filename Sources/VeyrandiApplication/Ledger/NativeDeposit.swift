public import Foundation
public import VeyrandiCore

public enum NativeDepositSettlementKind: Hashable, Sendable { case returned, retained }

/// Amounts of one refundable deposit in its original currency.
public struct NativeDepositState: Hashable, Sendable {
    public let paid: Money
    public let returned: Money
    public let retained: Money
    public let outstanding: Money
}

/// A refundable deposit leaves cash once and creates exposure. A return brings cash back without income. A retention
/// moves no cash and becomes cost. Both use the original account, currency and accepted conversion basis.
public enum NativeDeposit {
    /// The deposit of a deposit record or of one of its settlements.
    public static func source(of event: LedgerEvent, in book: LedgerBook) -> LedgerEvent? {
        if event.components.contains(where: { $0.purpose == .depositExposure }) { return event }
        guard event.components.contains(where: { [.depositReturn, .retainedDeposit].contains($0.purpose) }),
            let source = event.content.annotations.settles
        else { return nil }
        return book.events.first { candidate in
            candidate.id == source.id && candidate.metadata.state.isActive
                && candidate.components.contains { $0.purpose == .depositExposure }
        }
    }

    public static func state(
        of deposit: LedgerEvent, in book: LedgerBook, excluding excluded: EntityID<LedgerEvent>? = nil
    ) throws -> NativeDepositState {
        guard let paid = deposit.components.first(where: { $0.purpose == .depositExposure })?.amount else {
            throw DomainValidationError.invalidState("deposit source")
        }
        var returned = Money(.zero, currency: paid.currency)
        var retained = Money(.zero, currency: paid.currency)
        for event in book.linkedRecords(of: deposit.id) where event.id != excluded {
            for part in event.components {
                switch part.purpose {
                case .depositReturn: returned = try returned.adding(part.amount)
                case .retainedDeposit: retained = try retained.adding(part.amount)
                default: break
                }
            }
        }
        return .init(
            paid: paid, returned: returned, retained: retained,
            outstanding: try paid.subtracting(returned).subtracting(retained))
    }

    public static func prepare(  // swiftlint:disable:this function_parameter_count
        _ kind: NativeDepositSettlementKind, of deposit: LedgerEvent, amount: Money, on day: FinancialDate,
        book: LedgerBook, stamp: (deviceID: UUID, instant: Date), operationID: UUID, replacing: LedgerEvent? = nil
    ) throws -> LedgerCommand {
        guard book.events.contains(deposit), deposit.metadata.state.isActive,
            let paid = deposit.components.first(where: { $0.purpose == .depositExposure }),
            let movement = deposit.movements.first(where: { $0.component.id == paid.id }),
            let unit = book.units.first(where: { $0.id == movement.accountUnit.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("deposit source") }
        try amount.require(currency: paid.amount.currency)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        if let replacing { try NativeRecordCommand.requireCurrent(replacing, in: book) }
        guard day >= deposit.dates.financialDate else { throw DomainValidationError.invalidValue("settlement date") }
        let left = try state(of: deposit, in: book, excluding: replacing?.id).outstanding
        guard try left.subtracting(amount).isNegative == false else {
            throw DomainValidationError.invalidValue("settlement amount")
        }
        let cash = try cash(amount, of: deposit, unit: unit)
        if kind == .returned {
            try requireCashCovered(of: deposit, adding: cash, in: book, excluding: replacing?.id)
        }
        let event = try settlement(
            kind, of: deposit, amount: amount, cash: cash, unit: unit, day: day, stamp: stamp, replacing: replacing)
        guard let replacing else {
            return try LedgerCommand(
                identity: .init(
                    operationID: operationID,
                    payloadDigest: digest(kind, of: deposit, amount: amount, day: day, event: event, stamp: stamp)),
                operations: [.event(event)], authorDeviceID: stamp.deviceID, detailedHistory: true
            )
            .accepted(by: book, at: stamp.instant)
        }
        return try NativeRecordCommand.correcting(
            [event],
            intent: ["settlement", replacing.id.rawValue.uuidString, amount.amount.canonicalString, "\(day)"],
            book: book, deviceID: stamp.deviceID, operationID: operationID, at: stamp.instant)
    }

    /// The money of the original account. A foreign deposit keeps its accepted rate, so a missing current rate cannot
    /// revalue it.
    private static func cash(_ amount: Money, of deposit: LedgerEvent, unit: AccountUnit) throws -> Money {
        guard amount.currency != unit.currency else { return amount }
        let pair = CurrencyPair(source: amount.currency, destination: unit.currency)
        guard let basis = deposit.content.conversionRates.first(where: { $0.pair == pair }) else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        return try MoneyCalculations.converted(amount, using: basis).money
    }

    /// Rounding at the accepted rate cannot return more of the account's money than the deposit took.
    public static func requireCashCovered(
        of deposit: LedgerEvent, adding cash: Money? = nil, in book: LedgerBook,
        excluding excluded: EntityID<LedgerEvent>? = nil
    ) throws {
        guard let first = deposit.movements.first else { throw DomainValidationError.invalidState("deposit source") }
        let linked = book.linkedRecords(of: deposit.id).filter { $0.id != excluded }
        var left = Money(.zero, currency: first.amount.currency)
        for movement in deposit.movements where movement.accountUnit == first.accountUnit {
            left = try left.subtracting(movement.amount)
        }
        for movement in linked.flatMap(\.movements) where movement.accountUnit == first.accountUnit {
            left = try left.subtracting(movement.amount)
        }
        if let cash { left = try left.subtracting(cash) }
        guard !left.isNegative else { throw DomainValidationError.invalidValue("settlement amount") }
    }

    private static func settlement(  // swiftlint:disable:this function_parameter_count
        _ kind: NativeDepositSettlementKind, of deposit: LedgerEvent, amount: Money, cash: Money, unit: AccountUnit,
        day: FinancialDate, stamp: (deviceID: UUID, instant: Date), replacing: LedgerEvent?
    ) throws -> LedgerEvent {
        let metadata =
            try replacing?.metadata ?? RecordMetadata(spaceID: deposit.metadata.spaceID, createdAt: stamp.instant)
        let original = replacing?.components.first
        let source = deposit.components.first { $0.purpose == .depositExposure }
        let component = try EventComponent(
            id: original?.id ?? .init(), metadata: original?.metadata ?? metadata,
            purpose: kind == .returned ? .depositReturn : .retainedDeposit, amount: amount,
            counterparty: source?.counterparty)
        let movement = try AccountMovement(
            id: replacing?.movements.first?.id ?? .init(), metadata: replacing?.movements.first?.metadata ?? metadata,
            component: .init(spaceID: metadata.spaceID, id: component.id), unit: unit,
            amount: kind == .returned ? cash : Money(.zero, currency: unit.currency))
        return try LedgerEvent(
            id: replacing?.id ?? .init(), metadata: metadata,
            dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(
                    note: replacing?.content.note ?? deposit.content.note,
                    conversionRates: amount.currency == unit.currency ? [] : deposit.content.conversionRates,
                    place: replacing?.content.annotations.place,
                    settles: .init(spaceID: metadata.spaceID, id: deposit.id))))
    }

    private static func digest(  // swiftlint:disable:this function_parameter_count
        _ kind: NativeDepositSettlementKind, of deposit: LedgerEvent, amount: Money, day: FinancialDate,
        event: LedgerEvent, stamp: (deviceID: UUID, instant: Date)
    ) -> String {
        NativeRecordCommand.digest([
            kind == .returned ? "return" : "retain", deposit.id.rawValue.uuidString, event.id.rawValue.uuidString,
            amount.amount.canonicalString, amount.currency.code, "\(day.year)-\(day.month)-\(day.day)",
            stamp.deviceID.uuidString, String(stamp.instant.timeIntervalSinceReferenceDate),
        ])
    }
}

extension LedgerBook {
    /// Active records that return or close `source`: the refunds of a purchase, the settlements of a deposit.
    public func linkedRecords(of source: EntityID<LedgerEvent>) -> [LedgerEvent] {
        events.filter { $0.metadata.state.isActive && $0.content.annotations.settles?.id == source }
    }
}

extension LedgerCommand {
    fileprivate func accepted(by book: LedgerBook, at instant: Date) throws -> Self {
        _ = try book.applying(self, at: instant)
        return self
    }
}
