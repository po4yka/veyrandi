public struct EarningsBasis: Hashable, Sendable {
    public let period: FinancialDateRange
    public let netIncome: Money
    public let matchedHours: ExactRational?
    public init(period: FinancialDateRange, netIncome: Money, matchedHours: ExactRational?) throws {
        guard matchedHours?.isNegative != true else { throw DomainValidationError.invalidValue("working hours") }
        self.period = period
        self.netIncome = netIncome
        self.matchedHours = matchedHours
    }
}

public struct FinancialEquivalent: Hashable, Sendable {
    public let cost: Money
    public let earnings: [EarningsBasis]
    public let incomePeriods: ExactRational?
    public let workHours: ExactRational?
    public let credit: Money?
}

public enum FinancialEquivalentEngine {
    public static func earning(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        cost: Money, earnings: [EarningsBasis]
    ) throws -> FinancialCalculationResult<FinancialEquivalent> {
        try context.requireCurrent(current)
        guard earnings.count <= 4096 else { throw DomainValidationError.outOfRange("earnings count") }
        if cost.isNegative {
            return try .init(
                context: context, formula: "equivalent.earnings",
                value: FinancialEquivalent(
                    cost: cost, earnings: earnings, incomePeriods: .zero, workHours: .zero, credit: cost.negated()))
        }
        guard let first = earnings.first else {
            return try .init(context: context, formula: "equivalent.earnings", value: nil, gaps: ["earnings"])
        }
        guard earnings.allSatisfy({ $0.period == first.period }) else {
            return try .init(
                context: context, formula: "equivalent.earnings", value: nil, gaps: ["unmatched earnings periods"])
        }
        // A positive rate cannot change a sign, so the native amount decides before any conversion.
        guard earnings.allSatisfy({ $0.netIncome.isPositive }) else {
            return try .init(
                context: context, formula: "equivalent.earnings", value: nil, gaps: ["nonpositive job earnings"])
        }
        let currency =
            earnings.allSatisfy { $0.netIncome.currency == cost.currency }
            ? cost.currency : context.reportingCurrency
        let totals = try totals(earnings, context: context, currency: currency)
        guard let income = totals.income, income.isPositive,
            let selectedCost = try context.converted(cost, to: currency)
        else {
            return try .init(
                context: context, formula: "equivalent.earnings", value: nil,
                gaps: ["positive earnings or earnings FX"])
        }
        let periods = try selectedCost.value.divided(by: income)
        let hours = try totals.hours.map { try periods.multiplied(by: $0) }
        return try .init(
            context: context, formula: "equivalent.earnings",
            value: FinancialEquivalent(
                cost: cost, earnings: earnings, incomePeriods: periods, workHours: hours, credit: nil),
            gaps: hours == nil ? ["matched positive work hours"] : [])
    }

    private static func totals(
        _ earnings: [EarningsBasis], context: FinancialCalculationContext, currency: Currency
    ) throws -> (income: ExactRational?, hours: ExactRational?) {
        var income = ExactRational.zero
        var hours = ExactRational.zero
        var hoursComplete = true
        for job in earnings {
            guard let amount = try context.converted(job.netIncome, to: currency) else { return (nil, nil) }
            income = try income.adding(amount.value)
            if let time = job.matchedHours, time.isPositive {
                hours = try hours.adding(time)
            } else {
                hoursComplete = false
            }
        }
        return (income, hoursComplete ? hours : nil)
    }

    public static func saving(
        context: FinancialCalculationContext, current: CalculationReadBasis, need: Money, pace: SavingPace
    ) throws -> FinancialCalculationResult<SavingEquivalent> {
        try context.requireCurrent(current)
        if need.isNegative {
            return try .init(
                context: context, formula: "equivalent.saving",
                value: SavingEquivalent(need: need, pace: pace, periods: .zero, credit: need.negated()))
        }
        guard pace.amount.isPositive else {
            return try .init(context: context, formula: "equivalent.saving", value: nil, gaps: ["positive saving pace"])
        }
        let currency = need.currency == pace.amount.currency ? need.currency : context.reportingCurrency
        guard let selectedNeed = try context.converted(need, to: currency),
            let selectedPace = try context.converted(pace.amount, to: currency)
        else {
            return try .init(context: context, formula: "equivalent.saving", value: nil, gaps: ["saving FX"])
        }
        let periods = try selectedNeed.value.divided(by: selectedPace.value)
        return try .init(
            context: context, formula: "equivalent.saving",
            value: SavingEquivalent(need: need, pace: pace, periods: periods, credit: nil))
    }
}

public struct SavingPace: Hashable, Sendable {
    public let amount: Money
    public let observedPeriod: FinancialDateRange
    public init(amount: Money, observedPeriod: FinancialDateRange) {
        self.amount = amount
        self.observedPeriod = observedPeriod
    }
}

public struct SavingEquivalent: Hashable, Sendable {
    public let need: Money
    public let pace: SavingPace
    public let periods: ExactRational
    public let credit: Money?
}
