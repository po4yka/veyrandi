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
            funding.read.records.targets.first(where: { $0.id == target.id }) == target
        else {
            throw DomainValidationError.invalidValue("goal funding basis")
        }
        let context = try context.capturing(
            [
                PlanningEngineCapture.record(goal.id, goal.metadata),
                PlanningEngineCapture.record(target.id, target.metadata),
            ]
                + funding.read.records.allocations.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + funding.read.records.uses.map { PlanningEngineCapture.record($0.id, $0.metadata) })
        guard goal.metadata.state.hasFinancialEffect, target.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "goal-progress-v1", value: nil,
                gaps: ["inactive goal or target"])
        }
        var assignmentsKnown = true
        var funded = PlanningEngineArithmetic.zero(context.reportingCurrency)
        var gaps: [String] = funding.gaps.isEmpty ? [] : ["incomplete funding backing"]
        if funding.exactShortage.value.isPositive { gaps.append("funding shortage") }
        for allocation in funding.read.records.allocations where allocation.target == goal.target {
            guard let remaining = funding.outstanding[allocation.id] else { continue }
            guard let converted = try context.converted(remaining) else {
                assignmentsKnown = false
                gaps.append("goal assignment FX \(allocation.id.rawValue)")
                continue
            }
            funded = try funded.adding(converted)
        }
        let desired = try target.definition.target.flatMap { try context.converted($0) }
        if desired == nil { gaps.append("goal target unavailable") }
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
            context: context, formula: "goal-progress-v1",
            value: GoalProgressCalculation(
                target: goal.target, funded: funded, needed: needed,
                overfunded: overfunded, ratio: ratio), gaps: gaps)
    }
}
