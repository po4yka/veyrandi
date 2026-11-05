import CryptoKit
public import Foundation
public import VeyrandiCore

/// An explicit review assigns received cash to one retained envelope period.
public struct NativeCashBudgetAssignmentInput: Hashable, Sendable {
    public let budget: NativeCashBudgetSource
    public let period: BudgetPeriod
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let allocationID: EntityID<FundingAllocation>
    public let operationID: UUID
    public var source: FundingSource?

    public init(
        budget: NativeCashBudgetSource, period: BudgetPeriod, cutoff: FinancialDate, timeZoneIdentifier: String
    ) {
        self.budget = budget; self.period = period; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        allocationID = .init(); operationID = UUID(); source = nil
    }
    public init(
        restoringAllocationID: EntityID<FundingAllocation>, operationID: UUID, budget: NativeCashBudgetSource,
        period: BudgetPeriod, cutoff: FinancialDate, timeZoneIdentifier: String, source: FundingSource?
    ) throws {
        let space = budget.plan.budget.metadata.spaceID
        try period.metadata.require(spaceID: space)
        guard budget.plan.periods.contains(period) else { throw DomainValidationError.conflict }
        if case .accountUnit(let reference) = source { try reference.require(spaceID: space) }
        self.budget = budget; self.period = period; allocationID = restoringAllocationID
        self.operationID = operationID; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        self.source = source
    }

}

public struct NativeCashBudgetAssignmentPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let review: ReceivedCashAssignment
}

public enum NativeCashBudgetAssignmentPreparation {
    public static func prepare(
        _ input: NativeCashBudgetAssignmentInput, amount: Money, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date
    ) throws -> NativeCashBudgetAssignmentPrepared {
        let owner = input.budget
        let plan = owner.plan
        guard plan.budget.metadata.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard plan.budget.metadata.state.isActive, owner.target.metadata.state.isActive,
            owner.category.metadata.state.isActive,
            read.ledger.planning.budgets.contains(plan), read.ledger.planning.targets.contains(owner.target),
            read.ledger.catalog.categories.contains(owner.category), plan.periods.contains(input.period),
            input.period.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        let currency = plan.budget.definition.currency
        try amount.require(currency: currency); try amount.requireEntryPrecision()
        guard let source = input.source else { throw DomainValidationError.missingReference("funding source") }
        try requireSource(source, currency: currency, book: read.ledger)
        let allocation = try FundingAllocation(
            id: input.allocationID, metadata: .init(spaceID: read.ledger.spaceID, createdAt: instant),
            target: .init(spaceID: read.ledger.spaceID, id: owner.target.id),
            assignment: .init(
                money: amount, source: source, protected: owner.target.definition.purpose == .protectedReserve),
            period: input.period.definition.dates)
        let review = try ReceivedCashAssignment(
            basis: read.basis, cutoff: input.cutoff, currency: currency, allocation: allocation,
            timeZoneIdentifier: input.timeZoneIdentifier)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID, payloadDigest: digest(input, review: review, deviceID: deviceID)),
            operations: [.receivedCashAssignment(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis, review: review)
    }

    private static func requireSource(_ source: FundingSource, currency: Currency, book: LedgerBook) throws {
        guard case .accountUnit(let reference) = source else { return }
        try reference.require(spaceID: book.spaceID)
        guard let unit = book.units.first(where: { $0.id == reference.id }), unit.metadata.state.isActive,
            let account = book.accounts.first(where: { $0.id == unit.account.id }),
            account.metadata.state.isActive, account.inclusion.liquidFunding
        else { throw DomainValidationError.invalidState("ineligible funding source") }
        try Money(.zero, currency: unit.currency).require(currency: currency)
    }

    private static func digest(
        _ input: NativeCashBudgetAssignmentInput, review: ReceivedCashAssignment, deviceID: UUID
    ) throws -> String {
        let source: String
        switch review.allocation.assignment.source {
        case .pool: source = "pool"
        case .accountUnit(let reference): source = reference.id.rawValue.uuidString
        }
        let values = [
            review.basis.spaceID.rawValue.uuidString, review.basis.principal.rawValue.uuidString,
            review.basis.storeID.uuidString, String(review.basis.storeGeneration.rawValue),
            String(review.basis.accessRevision.generation.rawValue), review.allocation.id.rawValue.uuidString,
            review.allocation.target.id.rawValue.uuidString, input.budget.plan.budget.id.rawValue.uuidString,
            input.period.id.rawValue.uuidString, day(input.period.definition.dates.start),
            day(input.period.definition.dates.end),
            source, review.currency.code, review.allocation.assignment.money.amount.canonicalString,
            day(review.cutoff), review.timeZoneIdentifier, deviceID.uuidString,
            String(review.allocation.metadata.createdAt.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

    private static func day(_ value: FinancialDate) -> String { "\(value.year)-\(value.month)-\(value.day)" }
}
