public import Foundation
public import VeyrandiCore

public enum NativeDepositSettlementKind: Hashable, Sendable { case returned, retained }

public struct NativeDepositState: Hashable, Sendable {
    public let paid: Money
    public let returned: Money
    public let retained: Money
    public let outstanding: Money
}

public enum NativeDeposit {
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
        var cash = Money(.zero, currency: unit.currency)
        if kind == .returned {
            cash = try DepositReturnCash.next(amount, of: deposit, among: book.events, excluding: replacing?.id)
            guard cash.isPositive else { throw DomainValidationError.invalidValue("settlement amount") }
        }
        let event = try settlement(
            kind, of: deposit, amount: amount, cash: cash, unit: unit, day: day, stamp: stamp, replacing: replacing)
        guard let replacing else {
            return try LedgerCommand(
                identity: .init(
                    operationID: operationID,
                    payloadDigest: try digest(kind, of: deposit, amount: amount, day: day, event: event, stamp: stamp)),
                operations: [.event(event)], authorDeviceID: stamp.deviceID, detailedHistory: true
            )
            .accepted(by: book, at: stamp.instant)
        }
        return try NativeRecordCommand.correcting(
            [event],
            intent: ["settlement", replacing.id.rawValue.uuidString, amount.amount.canonicalString, "\(day)"],
            book: book, deviceID: stamp.deviceID, operationID: operationID, at: stamp.instant)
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
            amount: cash)
        return try LedgerEvent(
            id: replacing?.id ?? .init(), metadata: metadata,
            dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [movement], tagLinks: replacing?.content.tagLinks ?? [],
                annotations: .init(
                    note: replacing.map(\.content.note) ?? deposit.content.note,
                    conversionRates: amount.currency == unit.currency ? [] : deposit.content.conversionRates,
                    excludedFromReports: replacing?.content.annotations.excludedFromReports ?? false,
                    place: replacing?.content.annotations.place,
                    settles: .init(spaceID: metadata.spaceID, id: deposit.id))))
    }

    private static func digest(  // swiftlint:disable:this function_parameter_count
        _ kind: NativeDepositSettlementKind, of deposit: LedgerEvent, amount: Money, day: FinancialDate,
        event: LedgerEvent, stamp: (deviceID: UUID, instant: Date)
    ) throws -> String {
        try NativeRecordCommand.digest([
            kind == .returned ? "return" : "retain", deposit.id.rawValue.uuidString, event.id.rawValue.uuidString,
            amount.amount.canonicalString, amount.currency.code, "\(day.year)-\(day.month)-\(day.day)",
            stamp.deviceID.uuidString, String(stamp.instant.timeIntervalSinceReferenceDate),
        ])
    }
}

extension LedgerBook {
    public func linkedRecords(of source: EntityID<LedgerEvent>) -> [LedgerEvent] {
        let components = Set(events.first { $0.id == source }?.components.map(\.id) ?? [])
        return events.filter { event in
            guard event.metadata.state.isActive else { return false }
            return event.content.annotations.settles?.id == source
                || event.content.annotations.refundLinks.contains {
                    $0.metadata.state.isActive && $0.purchase.map { components.contains($0.id) } == true
                }
        }
    }
}

extension LedgerCommand {
    fileprivate func accepted(by book: LedgerBook, at instant: Date) throws -> Self {
        _ = try book.applying(self, at: instant)
        return self
    }
}
