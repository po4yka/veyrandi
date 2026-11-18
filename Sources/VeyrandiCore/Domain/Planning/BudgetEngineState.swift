struct BudgetCalculationState {
    let input: BudgetCalculationInput
    let context: FinancialCalculationContext
    let index: BudgetSpendingIndex
    var carry: ExactQuantity
    var carryKnown = true
    /// True while the carry flowing into the next period came from a period that ends after the cutoff.
    var carryProvisional = false
    /// The period whose rollover produced the carry that flows into the next period.
    var carrySource: EntityID<BudgetPeriod>?
    var results: [BudgetPeriodCalculation] = []
    var gaps: [String] = []
    init(input: BudgetCalculationInput, context: FinancialCalculationContext) throws {
        self.input = input
        self.context = context
        index = try BudgetSpendingIndex(input, cutoff: context.cutoff)
        carry = PlanningEngineArithmetic.zero(input.budget.definition.currency)
    }
    mutating func include(_ period: BudgetPeriod) throws {
        var found: [String] = []
        let spending = try BudgetEngine.spend(input, index: index, period: period, context: context, gaps: &found)
        let spendingKnown = found.isEmpty
        let cash =
            try input.budget.definition.mode == .cashAssignment
            ? BudgetEngine.cashFunding(input, period: period, context: context, gaps: &found) : nil
        let capacity =
            try input.budget.definition.mode == .cashAssignment
            ? cash?.assigned
            : period.definition.limit.flatMap { try context.converted($0, to: input.budget.definition.currency) }
        let effective =
            try input.budget.definition.mode == .cashAssignment
            ? capacity : capacity.flatMap { carryKnown ? try $0.adding(carry) : nil }
        let remaining =
            try input.budget.definition.mode == .cashAssignment
            ? cash?.outstanding : (spendingKnown ? effective?.subtracting(spending) : nil)
        let next =
            try period.definition.rollover.mode == .none
            ? PlanningEngineArithmetic.zero(input.budget.definition.currency)
            : remaining.map { try BudgetEngine.rollover($0, policy: period.definition.rollover) }
        if let gap = provisionalGap(effective: effective) { found.append(gap) }
        advanceCarry(after: period, next: next)
        let closed = input.retained.closedBases[period.id]
        if closed == nil, period.definition.closedSnapshot != nil { found.append("budget closed basis missing") }
        var periodGaps = BudgetEngine.tagged(found, period: period)
        if effective == nil { periodGaps.append("\(BudgetPeriodCalculation.capacityGap)\(period.id.rawValue)") }
        gaps.append(contentsOf: periodGaps.filter { !gaps.contains($0) })
        // A threshold needs a positive stated capacity, so carry alone gives no ratio.
        let stated = capacity?.value.isPositive ?? false
        let ratio =
            try spendingKnown && stated
            ? effective.flatMap { $0.value.isPositive ? try spending.value.divided(by: $0.value) : nil } : nil
        let exhausted =
            spendingKnown && spending.value.isPositive && stated && !(effective?.value.isPositive ?? true)
        if let closed { try closed.unit.requireMatching(spending.unit) }
        results.append(
            BudgetPeriodCalculation(
                period: period.id, spending: spending, capacity: effective,
                remaining: remaining, carry: next, ratio: ratio, capacityExhausted: exhausted, closedSpending: closed,
                closedDivergence: try spendingKnown ? closed.map { try spending.subtracting($0) } : nil,
                gaps: periodGaps))
    }

    /// The gap for provisional carry that flows into a period with a known capacity.
    private func provisionalGap(effective: ExactQuantity?) -> String? {
        guard carryProvisional, carryKnown, effective != nil, let source = carrySource else { return nil }
        return "budget carry provisional from \(source.rawValue)"
    }

    /// Carries the rollover of `period` into the next period. It is provisional when the period ends after the
    /// cutoff or when the carry it received was provisional.
    private mutating func advanceCarry(after period: BudgetPeriod, next: ExactQuantity?) {
        if next != nil {
            carrySource = period.id
            let carries = period.definition.rollover.mode != .none
            carryProvisional = carries && (carryProvisional || period.definition.dates.end > context.cutoff)
        }
        carry = next ?? carry
        carryKnown = next != nil
    }
}
