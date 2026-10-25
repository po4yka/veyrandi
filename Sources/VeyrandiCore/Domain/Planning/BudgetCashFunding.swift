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
        let records = source.funding.read.records
        let allocations = records.allocations.filter {
            $0.target == source.target && $0.metadata.state.hasFinancialEffect
        }
        guard !source.funding.gaps.contains(where: { blocks($0, allocations: allocations) }) else {
            gaps.append("budget funding incomplete")
            return nil
        }
        var assigned = PlanningEngineArithmetic.zero(input.budget.definition.currency)
        var outstanding = assigned
        for allocation in allocations {
            switch attribution(of: allocation, to: period.definition.dates, cutoff: context.cutoff) {
            case .disjoint: continue
            case .ambiguous:
                gaps.append("budget funding period")
                return nil
            case .contained: break
            }
            guard let amounts = try amounts(of: allocation, source: source, input: input, context: context, gaps: &gaps)
            else { return nil }
            assigned = try assigned.adding(amounts.assigned)
            outstanding = try outstanding.adding(amounts.outstanding)
        }
        return BudgetFundingAmounts(assigned: assigned, outstanding: outstanding)
    }
    /// Assigned and outstanding amounts of one allocation in the budget currency, or nil with a gap.
    private static func amounts(
        of allocation: FundingAllocation, source: BudgetCashFunding, input: BudgetCalculationInput,
        context: FinancialCalculationContext, gaps: inout [String]
    ) throws -> BudgetFundingAmounts? {
        let currency = input.budget.definition.currency
        let repaymentTargets = Set(
            source.funding.read.records.targets.filter { $0.definition.purpose == .debtRepayment }.map(\.id))
        // A card purchase moves funding to the repayment reserve while spending counts it in full.
        // The move must not shrink the capacity a second time.
        let released = source.funding.read.records.uses.filter {
            guard $0.allocation.id == allocation.id else { return false }
            switch $0.kind {
            case .consumed: return false
            case .reassigned(let destination, _): return !repaymentTargets.contains(destination.id)
            case .released: return true
            }
        }
        let net = try allocation.remaining(after: released)
        guard let remaining = source.funding.outstanding[allocation.id] else {
            gaps.append("budget funding outstanding")
            return nil
        }
        guard let total = try context.converted(net, to: currency),
            let remainder = try context.converted(remaining, to: currency)
        else {
            gaps.append("budget funding FX")
            return nil
        }
        return BudgetFundingAmounts(assigned: total, outstanding: remainder)
    }

    private enum Attribution { case contained, disjoint, ambiguous }

    /// An allocation counts when its period lies inside the budget period, or when it has no period and the
    /// budget period contains the cutoff. A disjoint allocation belongs to another period. Anything else
    /// cannot be attributed without inventing a split.
    private static func attribution(
        of allocation: FundingAllocation, to dates: FinancialDateRange, cutoff: FinancialDate
    ) -> Attribution {
        guard let range = allocation.period else { return dates.contains(cutoff) ? .contained : .ambiguous }
        if dates.start <= range.start && range.end <= dates.end { return .contained }
        return range.end < dates.start || dates.end < range.start ? .disjoint : .ambiguous
    }

    /// Outstanding and assigned amounts depend only on the target allocations, their uses and rates,
    /// so a gap blocks only when it concerns the source unit or the currency of a target allocation.
    private static func blocks(_ gap: FundingGap, allocations: [FundingAllocation]) -> Bool {
        switch gap {
        case .balance(let unit), .ineligibleSource(let unit):
            return allocations.contains { $0.assignment.source == .accountUnit(unit) }
        case .conversion(let pair):
            return allocations.contains { $0.assignment.money.currency == pair.source }
        }
    }

    static func captureFunding(_ input: BudgetCalculationInput) -> [CalculationInputRevision] {
        input.retained.cashFunding.values.flatMap {
            $0.funding.read.records.targets.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + $0.funding.read.records.allocations.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + $0.funding.read.records.uses.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
        }
    }
}
