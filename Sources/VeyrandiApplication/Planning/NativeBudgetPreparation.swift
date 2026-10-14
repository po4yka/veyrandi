import CryptoKit
public import Foundation
public import VeyrandiCore

/// Typed user choices. Currency remains unassigned until explicitly chosen for a new budget.
public struct NativeBudgetInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let budgetID: EntityID<Budget>
    public let operationID: UUID
    public let original: BudgetPlan?
    public var name: String
    public var currency: Currency?
    public var anchor: FinancialDate
    public var horizonEnd: FinancialDate
    public var cycle: BudgetCycle
    public var rollover: RolloverMode

    public init(spaceID: SpaceID, anchor: FinancialDate, horizonEnd: FinancialDate) {
        self.spaceID = spaceID; budgetID = .init(); operationID = UUID(); original = nil
        name = ""; currency = nil; self.anchor = anchor; self.horizonEnd = horizonEnd
        cycle = .months(1); rollover = .none
    }

    public init(editing original: BudgetPlan) throws {
        guard original.budget.definition.mode == .expenseLimit, original.budget.metadata.state.isActive else {
            throw DomainValidationError.invalidState("inactive or unsupported budget")
        }
        spaceID = original.budget.metadata.spaceID; budgetID = original.budget.id; operationID = UUID()
        self.original = original; name = original.budget.definition.name; currency = original.budget.definition.currency
        anchor = original.schedule.anchor; horizonEnd = original.schedule.horizon.end
        cycle = original.schedule.cycle; rollover = original.schedule.rollover.mode
    }
    /// Reconstructs the exact current draft format without minting new owner or operation identities.
    public init(
        restoringBudgetID: EntityID<Budget>, operationID: UUID, spaceID: SpaceID, original: BudgetPlan?,
        name: String, currency: Currency?, anchor: FinancialDate, horizonEnd: FinancialDate,
        cycle: BudgetCycle, rollover: RolloverMode
    ) throws {
        if let original {
            try original.budget.metadata.require(spaceID: spaceID)
            guard original.budget.id == restoringBudgetID, original.budget.definition.mode == .expenseLimit else {
                throw DomainValidationError.conflict
            }
        }
        self.spaceID = spaceID; budgetID = restoringBudgetID; self.operationID = operationID
        self.original = original; self.name = name; self.currency = currency
        self.anchor = anchor; self.horizonEnd = horizonEnd; self.cycle = cycle; self.rollover = rollover
    }

}

public struct NativeBudgetPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let plan: BudgetPlan
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis, plan: BudgetPlan) {
        self.command = command; self.expectedBasis = expectedBasis; self.plan = plan
    }
}

public struct NativeBudgetAmounts: Hashable, Sendable {
    public let limit: Money
    public let cap: Money?
    public init(limit: Money, cap: Money? = nil) { self.limit = limit; self.cap = cap }
}

public enum NativeBudgetPreparation {
    public static func prepare(
        _ input: NativeBudgetInput, amounts: NativeBudgetAmounts,
        read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeBudgetPrepared {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency else { throw DomainValidationError.missingReference("budget currency") }
        try amounts.limit.require(currency: currency); try amounts.limit.requireEntryPrecision()
        if let cap = amounts.cap {
            try cap.require(currency: currency); try cap.requireEntryPrecision(); try cap.requirePositive()
            guard input.rollover != .none else { throw DomainValidationError.invalidValue("cap without rollover") }
        }
        if let original = input.original {
            guard read.ledger.planning.budgets.contains(original), original.budget.metadata.state.isActive else {
                throw DomainValidationError.conflict
            }
        }
        let metadata = try RecordMetadata(
            spaceID: input.spaceID,
            createdAt: input.original?.budget.metadata.createdAt ?? instant, updatedAt: instant)
        let budget = try Budget(
            id: input.budgetID, metadata: metadata,
            definition: .init(name: input.name, mode: .expenseLimit, currency: currency))
        let policy = try BudgetRollover(
            mode: input.rollover, cap: amounts.cap,
            revision: rolloverRevision(input, amounts: amounts))
        let schedule = try BudgetSchedule(
            anchor: input.anchor, cycle: input.cycle,
            horizon: .init(start: input.anchor, end: input.horizonEnd), limit: amounts.limit, rollover: policy)
        let plan = try BudgetPlan.make(budget: budget, schedule: schedule, retaining: input.original)
        let expected = expectedRevisions(input)
        let digest = try payloadDigest(input, plan: plan, deviceID: deviceID, at: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest, expectedRevisions: expected), operations: [.budget(plan)],
            authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let accepted = trial.book.planning.budgets.first(where: { $0.budget.id == input.budgetID }) else {
            throw DomainValidationError.missingReference("prepared budget")
        }
        return .init(command: command, expectedBasis: read.basis, plan: accepted)
    }

    private static func rolloverRevision(_ input: NativeBudgetInput, amounts: NativeBudgetAmounts) throws -> Revision {
        guard let prior = input.original?.schedule.rollover else { return .initial }
        return prior.mode == input.rollover && prior.cap == amounts.cap ? prior.revision : try prior.revision.advanced()
    }

    private static func expectedRevisions(_ input: NativeBudgetInput) -> [ExpectedLedgerRevision] {
        guard let original = input.original else { return [] }
        let target = LedgerEntityReference.budget(.init(spaceID: input.spaceID, id: original.budget.id))
        return [.init(target: target, revision: original.budget.metadata.revision)]
    }

    private static func payloadDigest(
        _ input: NativeBudgetInput, plan: BudgetPlan, deviceID: UUID,
        at instant: Date
    ) throws -> String {
        let values = [
            input.spaceID.rawValue.uuidString, input.budgetID.rawValue.uuidString,
            input.name, plan.budget.definition.currency.code, plan.schedule.limit?.amount.canonicalString ?? "",
            plan.schedule.rollover.mode.rawValue, plan.schedule.rollover.cap?.amount.canonicalString ?? "",
            String(input.anchor.year), String(input.anchor.month), String(input.anchor.day),
            String(input.horizonEnd.year), String(input.horizonEnd.month), String(input.horizonEnd.day),
            cycleKey(input.cycle), String(input.original?.budget.metadata.revision.rawValue ?? 0),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

    private static func cycleKey(_ cycle: BudgetCycle) -> String {
        switch cycle {
        case .days(let count): "days:\(count)"
        case .weeks(let count): "weeks:\(count)"
        case .months(let count): "months:\(count)"
        case .years(let count): "years:\(count)"
        }
    }
}
