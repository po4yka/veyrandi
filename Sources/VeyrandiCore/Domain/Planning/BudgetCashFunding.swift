public struct BudgetCashFunding: Hashable, Sendable {
    public let target: ScopedReference<FundingTarget>
    public let funding: FundingRun
    public init(target: ScopedReference<FundingTarget>, funding: FundingRun) throws {
        try target.require(spaceID: funding.read.basis.spaceID)
        guard funding.read.records.targets.contains(where: { $0.id == target.id }) else {
            throw DomainValidationError.missingReference("budget funding target")
        }
        self.target = target
        self.funding = funding
    }
}
struct BudgetFundingAmounts {
    let assigned: ExactQuantity
    let outstanding: ExactQuantity
}
extension BudgetEngine {
    static func cashFunding(
        _ input: BudgetCalculationInput, period: BudgetPeriod,
        context: FinancialCalculationContext, gaps: inout [String]
    ) throws -> BudgetFundingAmounts? {
        guard let source = input.retained.cashFunding[period.id] else {
            gaps.append("budget funding missing")
            return nil
        }
        try source.funding.requireCurrent(context.basis)
        guard source.funding.read.cutoff == context.cutoff else { throw DomainValidationError.conflict }
        guard source.funding.isComplete else {
            gaps.append("budget funding incomplete")
            return nil
        }
        var assigned = PlanningEngineArithmetic.zero(input.budget.definition.currency)
        var outstanding = assigned
        for allocation in source.funding.read.records.allocations where allocation.target == source.target {
            guard allocation.metadata.state.hasFinancialEffect,
                allocation.period == period.definition.dates
                    || (allocation.period == nil && period.definition.dates.contains(context.cutoff))
            else { continue }
            let released = source.funding.read.records.uses.filter {
                guard $0.allocation.id == allocation.id else { return false }
                if case .consumed = $0.kind { return false }
                return true
            }
            let net = try allocation.remaining(after: released)
            guard let remaining = source.funding.outstanding[allocation.id],
                let total = try context.converted(net, to: input.budget.definition.currency),
                let remainder = try context.converted(remaining, to: input.budget.definition.currency)
            else {
                gaps.append("budget funding FX")
                return nil
            }
            assigned = try assigned.adding(total)
            outstanding = try outstanding.adding(remainder)
        }
        return BudgetFundingAmounts(assigned: assigned, outstanding: outstanding)
    }
    static func captureFunding(_ input: BudgetCalculationInput) -> [CalculationInputRevision] {
        input.retained.cashFunding.values.flatMap {
            $0.funding.read.records.targets.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + $0.funding.read.records.allocations.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + $0.funding.read.records.uses.map { PlanningEngineCapture.record($0.id, $0.metadata) }
        }
    }
}
