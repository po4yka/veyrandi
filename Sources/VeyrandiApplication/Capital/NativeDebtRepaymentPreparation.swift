import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeDebtRepaymentInput: Hashable, Sendable {
    public let source: DebtPlan
    public let operationID: UUID
    public let eventID: EntityID<LedgerEvent>
    public let settlementID: EntityID<DebtSettlement>
    public let components: [EntityID<EventComponent>]
    public let movements: [EntityID<AccountMovement>]
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public var unit: ScopedReference<AccountUnit>?
    public var confirmedOverpayment = false
    public var date: FinancialDate
    public init(source: DebtPlan, cutoff: FinancialDate, timeZoneIdentifier: String) {
        self.source = source; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier; date = cutoff
        operationID = UUID(); eventID = .init(); settlementID = .init()
        components = [.init(), .init(), .init()]; movements = [.init(), .init(), .init(), .init()]
    }
}
/// Calculates exact total cash in the application layer; views supply three original money portions.
public struct NativeDebtRepaymentAmounts: Hashable, Sendable {
    public let settlement: DebtSettlementAmounts
    public init(principal: Money, interest: Money, fees: Money) throws {
        settlement = try .init(
            principal: principal, interest: interest, fees: fees,
            actualMoney: principal.adding(interest).adding(fees))
    }
}

public struct NativeDebtRepaymentPrepared: Hashable, Sendable {
    public let review: ReviewedDebtSettlement
    public let projection: DebtRepaymentProjection
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}
public enum NativeDebtRepaymentPreparation {
    public static func prepare(
        _ input: NativeDebtRepaymentInput, amounts payment: NativeDebtRepaymentAmounts, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date
    ) throws -> NativeDebtRepaymentPrepared {
        guard let reference = input.unit, let unit = read.ledger.units.first(where: { $0.id == reference.id }),
            reference.spaceID == read.basis.spaceID, unit.metadata.state.isActive,
            read.ledger.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("debt repayment account unavailable") }
        let currency = input.source.debt.definition.principal.currency
        guard currency == unit.currency else { throw DomainValidationError.currencyMismatch }
        let amounts = payment.settlement
        let total = try amounts.principal.adding(amounts.interest).adding(amounts.fees)
        guard amounts.actualMoney == total, amounts.exchangeRate == nil else {
            throw DomainValidationError.invalidValue("debt repayment actual currency")
        }
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: instant)
        let parts = try actualParts(input, amounts: amounts, unit: unit, units: read.ledger.units, metadata: metadata)
        guard let root = parts.first else { throw DomainValidationError.invalidValue("empty debt repayment") }
        let event = try LedgerEvent(
            id: input.eventID, metadata: metadata,
            dates: .init(financialDate: input.date, recordedAt: instant),
            content: .init(components: parts.map(\.component), movements: parts.flatMap(\.movements)))
        let settlement = try DebtSettlement(
            id: input.settlementID, metadata: metadata,
            debt: .init(spaceID: read.basis.spaceID, id: input.source.debt.id), kind: .payment(root.actual.component),
            amounts: amounts)
        let review = try ReviewedDebtSettlement(
            basis: read.basis, source: input.source, event: event,
            settlement: .init(settlement, date: input.date, actualParts: parts.map(\.actual)),
            cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier,
            confirmedOverpayment: input.confirmedOverpayment)
        try review.requireCurrentDay(at: instant)
        let projection = try DebtRepaymentProjection.evaluate(review, in: read.ledger)
        let expected = ExpectedLedgerRevision(
            target: .debt(.init(spaceID: read.basis.spaceID, id: input.source.debt.id)),
            revision: input.source.debt.metadata.revision)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(
                    input, amounts: amounts, deviceID: deviceID, at: instant, confirmed: input.confirmedOverpayment),
                expectedRevisions: [expected]), operations: [.reviewedDebtSettlement(review)],
            authorDeviceID: deviceID, detailedHistory: true)
        if !projection.requiresOverpaymentConfirmation || input.confirmedOverpayment {
            _ = try read.ledger.applying(command, at: instant)
        }
        return .init(review: review, projection: projection, command: command, expectedBasis: read.basis)
    }
}

extension NativeDebtRepaymentPreparation {
    private struct ActualPart {
        let component: EventComponent
        let movements: [AccountMovement]
        let actual: DebtActualPart
    }
    private static func actualParts(
        _ input: NativeDebtRepaymentInput, amounts: DebtSettlementAmounts,
        unit: AccountUnit, units: [AccountUnit], metadata: RecordMetadata
    ) throws -> [ActualPart] {
        let portions: [(Money, DebtSettlementPortion, ComponentPurpose)] = [
            (amounts.principal, .principal, .debtPrincipal), (amounts.interest, .interest, .interest),
            (amounts.fees, .fees, input.source.debt.definition.direction == .owed ? .fee : .income),
        ]
        return try portions.enumerated().compactMap { index, portion in
            guard !portion.0.isZero else { return nil }
            let component = try EventComponent(
                id: input.components[index], metadata: metadata,
                purpose: portion.2, amount: portion.0)
            let reference = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: component.id)
            let money = try input.source.debt.definition.direction == .owed ? portion.0.negated() : portion.0
            let movement = try AccountMovement(
                id: input.movements[index], metadata: metadata,
                component: reference, unit: unit, amount: money)
            var movements = [movement]
            // The linked liability side balances the principal, so the transfer is not an expense.
            if portion.1 == .principal, let linked = input.source.debt.definition.liabilityAccount,
                let linkedUnit = units.first(where: { $0.id == linked.id })
            {
                movements.append(
                    try AccountMovement(
                        id: input.movements[3], metadata: metadata, component: reference, unit: linkedUnit,
                        amount: money.negated()))
            }
            return ActualPart(
                component: component, movements: movements,
                actual: try .init(component: reference, actualMoney: portion.0, portion: portion.1))
        }
    }
    private static func digest(
        _ input: NativeDebtRepaymentInput, amounts: DebtSettlementAmounts,
        deviceID: UUID, at instant: Date, confirmed: Bool
    ) throws -> String {
        let values = [
            input.source.debt.id.rawValue.uuidString, String(input.source.debt.metadata.revision.rawValue),
            input.operationID.uuidString, input.eventID.rawValue.uuidString, input.settlementID.rawValue.uuidString,
            input.unit?.id.rawValue.uuidString ?? "", amounts.principal.amount.canonicalString,
            amounts.interest.amount.canonicalString, amounts.fees.amount.canonicalString,
            amounts.principal.currency.code, String(describing: input.date), String(describing: input.cutoff),
            input.timeZoneIdentifier, String(confirmed), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
