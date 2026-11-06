public import Foundation

public enum DebtSettlementChange: Hashable, Sendable {
    /// A noncash reduction with a reason. It creates no event and moves no cash.
    case waiver(DatedDebtSettlement)
    /// Removes one effective settlement. A payment also moves its cash event to Trash.
    case reversal(EntityID<DebtSettlement>)
}

extension DomainValidationError {
    /// The settlement is missing or already reversed.
    public static let debtSettlementUnavailable = invalidState("debt settlement unavailable")
    /// A waiver is above the principal, interest or fees outstanding on its date.
    public static let debtWaiverExceedsOutstanding = invalidState("debt waiver exceeds outstanding")
    /// A waiver before a later settlement would turn that settlement into overpayment credit with no review.
    public static let debtWaiverBeforeSettlement = invalidState("debt waiver before settlement")
    /// An effective settlement was reviewed against this value. Reverse it first.
    public static let debtBasisSettled = invalidState("settled debt basis")
}

/// A local correction of debt history. It carries no lender or provider authority.
public struct ReviewedDebtSettlementChange: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let source: DebtPlan
    public let change: DebtSettlementChange
    public let reason: String
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String

    /// The reason is trimmed and keeps 1 to 200 characters.
    public init(
        basis: CalculationReadBasis, source: DebtPlan, change: DebtSettlementChange, reason: String,
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws {
        try source.debt.metadata.require(spaceID: basis.spaceID)
        let trimmed = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...200).contains(trimmed.count) else {
            throw DomainValidationError.invalidValue("debt settlement reason")
        }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("debt financial timezone")
        }
        switch change {
        case .waiver(let dated):
            try dated.settlement.metadata.require(spaceID: basis.spaceID)
            guard case .waiver = dated.settlement.kind, dated.settlement.debt.id == source.debt.id,
                dated.date >= source.opened, dated.date <= cutoff, dated.reason == trimmed
            else { throw DomainValidationError.invalidValue("debt waiver review") }
        case .reversal(let id):
            guard source.settlements.contains(where: { $0.settlement.id == id }) else {
                throw DomainValidationError.debtSettlementUnavailable
            }
        }
        self.basis = basis; self.source = source; self.change = change; self.reason = trimmed
        self.cutoff = cutoff; self.timeZoneIdentifier = zone.identifier
    }

    public func requireCurrentDay(at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("debt financial timezone")
        }
        guard today == cutoff else {
            throw DomainValidationError.invalidState("debt settlement review date changed")
        }
    }

    /// The cash event of a reversed payment.
    func cashEvent(in book: LedgerBook) throws -> LedgerEvent? {
        guard case .reversal(let id) = change else { return nil }
        guard let dated = source.settlements.first(where: { $0.settlement.id == id }) else {
            throw DomainValidationError.debtSettlementUnavailable
        }
        guard case .payment(let root) = dated.settlement.kind else { return nil }
        guard let event = book.events.first(where: { $0.components.contains { $0.id == root.id } }),
            event.metadata.state.hasFinancialEffect, !event.isBilateralSide
        else { throw DomainValidationError.debtSettlementUnavailable }
        return event
    }
}

/// The debt and the cash read after the change. The preview applies the same command that the save keeps.
public struct DebtSettlementChangeProjection: Hashable, Sendable {
    public let before: DebtPosition
    public let after: DebtPosition
    public let settlement: DatedDebtSettlement
    public let event: LedgerEvent?
    public let beforeBalances: [LedgerUnitBalance]
    public let balances: [LedgerUnitBalance]

    public static func evaluate(
        _ review: ReviewedDebtSettlementChange, read: FinancialEngineRead, at instant: Date
    ) throws -> Self {
        let book = read.ledger
        let space = book.spaceID
        let event = try review.cashEvent(in: book)
        let preview = try LedgerCommand(
            identity: .init(
                payloadDigest: "debt settlement preview", expectedRevisions: review.expectedRevisions(event)),
            operations: [.reviewedDebtSettlementChange(review)], authorDeviceID: UUID(), detailedHistory: true,
            reason: review.reason)
        let candidate = try book.applying(preview, at: instant).book
        guard let next = candidate.capital.debts.first(where: { $0.debt.id == review.source.debt.id }) else {
            throw DomainValidationError.missingReference("changed debt")
        }
        let context = try FinancialCalculationContext(
            basis: review.basis, cutoff: review.cutoff, reportingCurrency: next.debt.definition.principal.currency)
        let basis = try CalculationReadBasis(
            spaceID: space, principal: read.basis.principal, storeID: read.basis.storeID,
            storeGeneration: candidate.generation, accessRevision: read.basis.accessRevision)
        let afterContext = try FinancialCalculationContext(
            basis: basis, cutoff: review.cutoff, reportingCurrency: next.debt.definition.principal.currency)
        guard
            let first = try DebtEngine.evaluate(
                review.source.calculation(events: book.events), context: context, currentBasis: review.basis
            ).value,
            let last = try DebtEngine.evaluate(
                next.calculation(events: candidate.events), context: afterContext, currentBasis: basis
            ).value
        else { throw DomainValidationError.invalidState("debt settlement calculation unavailable") }
        let id: EntityID<DebtSettlement>
        switch review.change {
        case .waiver(let dated): id = dated.settlement.id
        case .reversal(let reversed): id = reversed
        }
        guard let settlement = next.settlements.first(where: { $0.settlement.id == id }) else {
            throw DomainValidationError.debtSettlementUnavailable
        }
        return .init(
            before: first, after: last, settlement: settlement, event: event,
            beforeBalances: try book.balances(asOf: review.cutoff),
            balances: try candidate.balances(asOf: review.cutoff))
    }
}

extension ReviewedDebtSettlementChange {
    public func expectedRevisions(_ event: LedgerEvent?) -> [ExpectedLedgerRevision] {
        let debt = ExpectedLedgerRevision(
            target: .debt(.init(spaceID: basis.spaceID, id: source.debt.id)), revision: source.debt.metadata.revision)
        guard let event else { return [debt] }
        return [
            debt,
            .init(target: .event(.init(spaceID: basis.spaceID, id: event.id)), revision: event.metadata.revision),
        ]
    }
}

extension LedgerBook {
    /// A change keeps its reviewed reason in the detailed history of its own command.
    func requireDebtSettlementChangeAlone(_ command: LedgerCommand) throws {
        for case .reviewedDebtSettlementChange(let review) in command.operations {
            guard command.operations.count == 1, command.detailedHistory, command.reason == review.reason else {
                throw DomainValidationError.invalidValue("debt settlement change requires separate review")
            }
        }
    }
}
