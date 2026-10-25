public struct GoalProgressCalculation: Hashable, Sendable {
    public let target: ScopedReference<FundingTarget>
    public let funded: ExactQuantity
    public let needed: ExactQuantity?
    public let overfunded: ExactQuantity?
    public let ratio: ExactRational?
}
public enum GoalProgress {
    public typealias Result = FinancialCalculationResult<GoalProgressCalculation>
    public static func evaluate(
        goal: SavingsGoal, target: FundingTarget, funding: FundingRun,
        context: FinancialCalculationContext, current: CalculationReadBasis
    ) throws -> Result {
        try context.requireCurrent(current)
        try funding.requireCurrent(current)
        try goal.metadata.require(spaceID: current.spaceID)
        try target.metadata.require(spaceID: current.spaceID)
        guard goal.target.id == target.id, funding.read.cutoff == context.cutoff,
            funding.read.reportingCurrency == context.reportingCurrency,
            funding.read.records.targets.first(where: { $0.id == target.id }) == target
        else {
            throw DomainValidationError.invalidValue("goal funding basis")
        }
        let context = try context.capturing(
            [
                FinancialInputCapture.record(goal.id, metadata: goal.metadata),
                FinancialInputCapture.record(target.id, metadata: target.metadata),
            ]
                + funding.read.records.allocations.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + funding.read.records.uses.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) })
        guard goal.metadata.state.hasFinancialEffect, target.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "goal-progress-v2", value: nil,
                gaps: ["inactive goal or target"])
        }
        let desired = target.definition.target.map(MoneyCalculations.quantity)
        let currency = target.definition.target?.currency ?? context.reportingCurrency
        var gaps: [String] = funding.gaps.isEmpty ? [] : ["incomplete funding backing"]
        if funding.exactShortage.value.isPositive { gaps.append("funding shortage") }
        let (funded, assignmentsKnown) = try fundedAmount(
            for: goal.target, in: funding, currency: currency, context: context, gaps: &gaps)
        if desired == nil { gaps.append("goal target missing") }
        let needed = try (assignmentsKnown ? desired : nil).map {
            PlanningEngineArithmetic.positive(try $0.subtracting(funded))
        }
        let overfunded = try (assignmentsKnown ? desired : nil).map {
            PlanningEngineArithmetic.positive(try funded.subtracting($0))
        }
        let ratio = try (assignmentsKnown ? desired : nil).flatMap {
            $0.value.isPositive ? try funded.value.divided(by: $0.value) : nil
        }
        return try FinancialCalculationResult(
            context: context, formula: "goal-progress-v2",
            value: GoalProgressCalculation(
                target: goal.target, funded: funded, needed: needed,
                overfunded: overfunded, ratio: ratio), gaps: gaps)
    }

    /// Sums the outstanding assignments of one target in `currency`. A missing rate adds a gap.
    private static func fundedAmount(
        for target: ScopedReference<FundingTarget>, in funding: FundingRun, currency: Currency,
        context: FinancialCalculationContext, gaps: inout [String]
    ) throws -> (funded: ExactQuantity, isKnown: Bool) {
        var funded = PlanningEngineArithmetic.zero(currency)
        var isKnown = true
        for allocation in funding.read.records.allocations where allocation.target == target {
            guard let remaining = funding.outstanding[allocation.id], !remaining.isZero else { continue }
            guard let converted = try context.converted(remaining, to: currency) else {
                isKnown = false
                let gap = "goal assignment FX \(remaining.currency.code)/\(currency.code)"
                if !gaps.contains(gap) { gaps.append(gap) }
                continue
            }
            funded = try funded.adding(converted)
        }
        return (funded, isKnown)
    }
}
