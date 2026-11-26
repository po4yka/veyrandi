extension BudgetEngine {
    public static func dailySpending(
        _ input: BudgetCalculationInput, period: BudgetPeriod, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<[FinancialDate: ExactQuantity]> {
        try context.requireCurrent(current)
        try validate(input, context: context)
        guard let period = input.periods.first(where: { $0.id == period.id }) else {
            throw DomainValidationError.missingReference("budget period")
        }
        let context = try capturing(input, in: context)
        guard input.budget.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "budget-daily-v1", value: nil, gaps: ["inactive budget"])
        }
        guard period.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "budget-daily-v1", value: nil, gaps: ["inactive budget period"])
        }
        let index = try BudgetSpendingIndex(input, cutoff: context.cutoff)
        let spender = BudgetSpender(input: input, index: index, context: context)
        var days: [FinancialDate: ExactQuantity] = [:]
        var found: [String] = []
        for entry in index.entries(in: period.definition.dates) {
            var spent = PlanningEngineArithmetic.zero(input.budget.definition.currency)
            try spender.accumulate(entry, total: &spent, gaps: &found)
            guard let day = entry.day else { continue }
            days[day] = try days[day].map { try $0.adding(spent) } ?? spent
        }
        return try FinancialCalculationResult(
            context: context, formula: "budget-daily-v1", value: days.filter { !$0.value.value.isZero },
            gaps: tagged(found, period: period))
    }
}
