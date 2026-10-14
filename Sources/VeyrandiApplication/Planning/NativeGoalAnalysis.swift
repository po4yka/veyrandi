public import VeyrandiCore

public struct NativeGoalEvaluation: Hashable, Sendable {
    public let source: NativeGoalSource
    public let funding: FundingRun
    public let progress: GoalProgress.Result
    public init(source: NativeGoalSource, funding: FundingRun, progress: GoalProgress.Result) {
        self.source = source; self.funding = funding; self.progress = progress
    }
}

public enum NativeGoalAnalysis {
    public static func evaluate(
        goalID: EntityID<SavingsGoal>, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> NativeGoalEvaluation {
        guard let goal = read.ledger.planning.goals.first(where: { $0.id == goalID }),
            let target = read.ledger.planning.targets.first(where: { $0.id == goal.target.id }),
            let currency = target.definition.target?.currency
        else { throw DomainValidationError.missingReference("goal target money") }
        var records = FundingRecords()
        records.targets = read.ledger.planning.targets; records.allocations = read.ledger.planning.allocations
        records.uses = read.ledger.planning.uses
        let captured = try read.fundingRead(cutoff: cutoff, reportingCurrency: currency, records: records)
        let funding = try FundingEngine.evaluate(read: captured, currentReadBasis: read.basis)
        let context = try FinancialCalculationContext(basis: read.basis, cutoff: cutoff, reportingCurrency: currency)
        let result = try GoalProgress.evaluate(
            goal: goal, target: target, funding: funding, context: context, current: read.basis)
        return try .init(source: .init(goal: goal, target: target), funding: funding, progress: result)
    }
}
