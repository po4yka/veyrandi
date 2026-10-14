import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeCashBudgetUseChoice: Hashable, Sendable {
    case consumed(event: LedgerEvent, component: EntityID<EventComponent>)
    case released(confirmedProtectedRelease: Bool)
}

/// Raw review intent retains exact source records until an accepted command resolves it.
public struct NativeCashBudgetUseInput: Hashable, Sendable {
    public let budget: NativeCashBudgetSource
    public let period: BudgetPeriod
    public let allocation: FundingAllocation
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let useID: EntityID<FundingUse>
    public let operationID: UUID
    public var choice: NativeCashBudgetUseChoice?

    public init(
        budget: NativeCashBudgetSource, period: BudgetPeriod, allocation: FundingAllocation,
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) {
        self.budget = budget; self.period = period; self.allocation = allocation
        self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        useID = .init(); operationID = UUID(); choice = nil
    }
    public init(
        restoringUseID: EntityID<FundingUse>, operationID: UUID, budget: NativeCashBudgetSource,
        period: BudgetPeriod, allocation: FundingAllocation, cutoff: FinancialDate,
        timeZoneIdentifier: String, choice: NativeCashBudgetUseChoice?
    ) throws {
        let space = budget.plan.budget.metadata.spaceID
        try period.metadata.require(spaceID: space); try allocation.metadata.require(spaceID: space)
        guard budget.plan.periods.contains(period), allocation.target.id == budget.target.id,
            allocation.period == period.definition.dates
        else { throw DomainValidationError.conflict }
        if case .consumed(let event, let component) = choice {
            try event.metadata.require(spaceID: space)
            guard event.components.contains(where: { $0.id == component }) else { throw DomainValidationError.conflict }
        }
        self.budget = budget; self.period = period; self.allocation = allocation
        self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        useID = restoringUseID; self.operationID = operationID; self.choice = choice
    }

}

public struct NativeCashBudgetUsePrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let review: ReviewedFundingUse
}

public enum NativeCashBudgetUsePreparation {
    public static func prepare(
        _ input: NativeCashBudgetUseInput, amount: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeCashBudgetUsePrepared {
        let owner = input.budget
        let space = read.ledger.spaceID
        guard owner.plan.budget.metadata.spaceID == space else { throw DomainValidationError.scopeMismatch }
        guard read.ledger.planning.budgets.contains(owner.plan), read.ledger.planning.targets.contains(owner.target),
            read.ledger.catalog.categories.contains(owner.category), owner.plan.periods.contains(input.period),
            read.ledger.planning.allocations.contains(input.allocation)
        else { throw DomainValidationError.conflict }
        try amount.require(currency: owner.plan.budget.definition.currency)
        try amount.require(currency: input.allocation.assignment.money.currency)
        try amount.requirePositive(); try amount.requireEntryPrecision()
        guard let choice = input.choice else { throw DomainValidationError.missingReference("funding use choice") }
        let kind: FundingUseKind
        switch choice {
        case .consumed(let event, let component):
            guard read.ledger.events.contains(event), event.components.contains(where: { $0.id == component }) else {
                throw DomainValidationError.conflict
            }
            kind = .consumed(.init(spaceID: space, id: component))
        case .released(let confirmed): kind = .released(confirmedProtectedRelease: confirmed)
        }
        let use = try FundingUse(
            id: input.useID, metadata: .init(spaceID: space, createdAt: instant),
            allocation: .init(spaceID: space, id: input.allocation.id), money: amount, kind: kind)
        let review = try ReviewedFundingUse(
            basis: read.basis, cutoff: input.cutoff, currency: amount.currency,
            budget: .init(spaceID: space, id: owner.plan.budget.id),
            period: .init(spaceID: space, id: input.period.id), use: use, timeZoneIdentifier: input.timeZoneIdentifier)
        let command = try LedgerCommand(
            identity: .init(operationID: input.operationID, payloadDigest: digest(review, deviceID: deviceID)),
            operations: [.reviewedFundingUse(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis, review: review)
    }
    private static func digest(_ review: ReviewedFundingUse, deviceID: UUID) throws -> String {
        let kind: String
        switch review.use.kind {
        case .consumed(let actual): kind = "consumed:" + actual.id.rawValue.uuidString
        case .released(let confirmed): kind = "released:" + String(confirmed)
        case .reassigned: throw DomainValidationError.invalidValue("funding use requires destination review")
        }
        let values = [
            review.basis.spaceID.rawValue.uuidString, review.basis.principal.rawValue.uuidString,
            review.basis.storeID.uuidString, String(review.basis.storeGeneration.rawValue),
            String(review.basis.accessRevision.generation.rawValue), review.budget.id.rawValue.uuidString,
            review.period.id.rawValue.uuidString, review.use.allocation.id.rawValue.uuidString,
            review.use.id.rawValue.uuidString, review.currency.code, review.use.money.amount.canonicalString, kind,
            "\(review.cutoff.year)-\(review.cutoff.month)-\(review.cutoff.day)", review.timeZoneIdentifier,
            deviceID.uuidString, String(review.use.metadata.createdAt.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

}
