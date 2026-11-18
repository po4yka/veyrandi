import CryptoKit
public import Foundation
public import VeyrandiCore

/// Cover moves limit into one overspent envelope for one period. The IDs stay the same on retry.
public struct NativeBudgetCoverInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let budgetID: EntityID<Budget>
    public let periodID: EntityID<BudgetPeriod>
    public let destination: EntityID<BudgetRule>
    public let operationID: UUID
    public let moveID: EntityID<BudgetLimitMove>

    public init(
        spaceID: SpaceID, budgetID: EntityID<Budget>, periodID: EntityID<BudgetPeriod>,
        destination: EntityID<BudgetRule>, operationID: UUID, moveID: EntityID<BudgetLimitMove>
    ) {
        self.spaceID = spaceID; self.budgetID = budgetID; self.periodID = periodID
        self.destination = destination; self.operationID = operationID; self.moveID = moveID
    }

    public init(plan: BudgetPlan, period: BudgetPeriod, destination: EntityID<BudgetRule>) {
        self.init(
            spaceID: plan.budget.metadata.spaceID, budgetID: plan.budget.id, periodID: period.id,
            destination: destination, operationID: UUID(), moveID: .init())
    }
}

/// The reviewed Cover command and its preview. `source` and `destination` are the figures before the move.
public struct NativeBudgetCoverPrepared: Hashable, Sendable {
    public let prepared: NativeBudgetPrepared
    public let amount: Money
    public let source: NativeBudgetEnvelopeFigures
    public let destination: NativeBudgetEnvelopeFigures
    public let sourceAfter: Money
    public let destinationAfter: Money
    public let total: Money
}

public enum NativeBudgetCoverPreparation {
    /// The envelopes with an available amount above zero, in envelope order, without the destination.
    public static func donors(  // swiftlint:disable:this function_parameter_count
        _ plan: BudgetPlan, period: BudgetPeriod, destination: EntityID<BudgetRule>, read: FinancialEngineRead,
        cutoff: FinancialDate, rates: [ExchangeRateBasis] = []
    ) throws -> [NativeBudgetEnvelopeFigures] {
        try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: period, read: read, cutoff: cutoff, rates: rates
        ).filter {
            $0.ruleID != destination && ($0.available?.isPositive ?? false)
        }
    }

    /// The overspend of the destination, or nil when it is not over.
    public static func suggestedAmount(_ destination: NativeBudgetEnvelopeFigures) -> Money? {
        guard let remaining = destination.remaining, remaining.isNegative, let overspend = try? remaining.negated()
        else { return nil }
        return overspend
    }

    public static func prepare(  // swiftlint:disable:this function_parameter_count
        _ input: NativeBudgetCoverInput, source: EntityID<BudgetRule>, amount: Money, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []
    ) throws -> NativeBudgetCoverPrepared {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard
            let plan = read.ledger.planning.budgets.first(where: { $0.budget.id == input.budgetID }),
            plan.budget.metadata.state.isActive, plan.hasEnvelopes,
            let period = plan.periods.first(where: { $0.id == input.periodID })
        else { throw DomainValidationError.conflict }
        guard source != input.destination else { throw DomainValidationError.invalidValue("budget limit move route") }
        try amount.require(currency: plan.budget.definition.currency)
        try amount.requirePositive(); try amount.requireEntryPrecision()
        let figures = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: period, read: read, cutoff: cutoff, rates: rates)
        guard let donor = figures.first(where: { $0.ruleID == source }),
            let target = figures.first(where: { $0.ruleID == input.destination })
        else { throw DomainValidationError.missingReference("budget envelope") }
        guard let left = donor.exactRemaining,
            try MoneyCalculations.quantity(amount).value.compared(to: left.value) != .orderedDescending
        else { throw DomainValidationError.outOfRange("budget envelope remaining") }
        let owner = ScopedReference<Budget>(spaceID: input.spaceID, id: plan.budget.id)
        let move = try BudgetLimitMove(
            id: input.moveID, metadata: RecordMetadata(spaceID: input.spaceID, createdAt: instant),
            budget: owner, period: period.id, source: source, destination: input.destination, money: amount)
        let moved = try BudgetPlan(
            budget: plan.budget, schedule: plan.schedule, periods: plan.periods, rules: plan.rules,
            fundingTarget: plan.fundingTarget, limitMoves: plan.limitMoves + [move])
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, source: source, amount: amount, plan: plan, deviceID: deviceID),
                expectedRevisions: [
                    .init(target: .budget(owner), revision: plan.budget.metadata.revision)
                ]),
            operations: [.budget(moved)], authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let accepted = trial.book.planning.budgets.first(where: { $0.budget.id == plan.budget.id }),
            let total = accepted.schedule.limit
        else { throw DomainValidationError.missingReference("prepared budget") }
        return NativeBudgetCoverPrepared(
            prepared: .init(command: command, expectedBasis: read.basis, plan: accepted), amount: amount,
            source: donor, destination: target,
            sourceAfter: try accepted.envelopeCapacity(rule: source, period: period.id),
            destinationAfter: try accepted.envelopeCapacity(rule: input.destination, period: period.id), total: total)
    }

    private static func digest(
        _ input: NativeBudgetCoverInput, source: EntityID<BudgetRule>, amount: Money, plan: BudgetPlan,
        deviceID: UUID
    ) throws -> String {
        let values = [
            "budget-cover", input.spaceID.rawValue.uuidString, input.budgetID.rawValue.uuidString,
            input.periodID.rawValue.uuidString, source.rawValue.uuidString, input.destination.rawValue.uuidString,
            input.moveID.rawValue.uuidString, amount.currency.code, amount.amount.canonicalString,
            String(plan.budget.metadata.revision.rawValue), deviceID.uuidString,
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
