public struct BudgetSpendingSlice: Hashable, Sendable {
    public let day: FinancialDate
    public let component: EventComponent
    public let split: ClassificationSplit?

    public var money: Money { split?.amount ?? component.amount }
    public var refund: Bool { component.purpose == .refund }
}

extension BudgetEngine {
    public static func dailySpending(
        _ input: BudgetCalculationInput, period: BudgetPeriod, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<[FinancialDate: ExactQuantity]> {
        func days(
            _ spender: BudgetSpender, _ entries: [BudgetSpendingIndex.Entry], _ gaps: inout [String]
        ) throws -> [FinancialDate: ExactQuantity] {
            var days: [FinancialDate: ExactQuantity] = [:]
            for entry in entries {
                var spent = PlanningEngineArithmetic.zero(input.budget.definition.currency)
                _ = try spender.accumulate(entry, total: &spent, gaps: &gaps)
                guard let day = entry.day else { continue }
                days[day] = try days[day].map { try $0.adding(spent) } ?? spent
            }
            return days.filter { !$0.value.value.isZero }
        }
        return try perDay(input, period: period, at: (context, current), formula: "budget-daily-v1", days)
    }

    public static func dailySlices(
        _ input: BudgetCalculationInput, period: BudgetPeriod, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<[BudgetSpendingSlice]> {
        func slices(
            _ spender: BudgetSpender, _ entries: [BudgetSpendingIndex.Entry], _ gaps: inout [String]
        ) throws -> [BudgetSpendingSlice] {
            var slices: [BudgetSpendingSlice] = []
            for entry in entries {
                try spender.each(entry, gaps: &gaps) { slice, _ in slices.append(slice) }
            }
            return slices
        }
        return try perDay(input, period: period, at: (context, current), formula: "budget-slices-v1", slices)
    }

    private static func perDay<Value>(
        _ input: BudgetCalculationInput, period: BudgetPeriod,
        at read: (context: FinancialCalculationContext, current: CalculationReadBasis), formula: String,
        _ body: (BudgetSpender, [BudgetSpendingIndex.Entry], inout [String]) throws -> Value
    ) throws -> FinancialCalculationResult<Value> {
        try read.context.requireCurrent(read.current)
        try validate(input, context: read.context)
        guard let period = input.periods.first(where: { $0.id == period.id }) else {
            throw DomainValidationError.missingReference("budget period")
        }
        let context = try capturing(input, in: read.context)
        guard input.budget.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: formula, value: nil, gaps: ["inactive budget"])
        }
        guard period.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: formula, value: nil, gaps: ["inactive budget period"])
        }
        let index = try BudgetSpendingIndex(input, cutoff: context.cutoff)
        let spender = BudgetSpender(input: input, index: index, context: context)
        var found: [String] = []
        let value = try body(spender, index.entries(in: period.definition.dates), &found)
        return try FinancialCalculationResult(
            context: context, formula: formula, value: value, gaps: tagged(found, period: period))
    }
}
