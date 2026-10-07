public struct CapitalGrowthPeriod: Hashable, Sendable {
    public let date: FinancialDate
    public let returnRate: ExactRational
    public let inflationRate: ExactRational
    public let flows: CapitalGrowthFlows
    public let costs: CapitalGrowthCosts
    public init(
        date: FinancialDate, returnRate: ExactRational, inflationRate: ExactRational,
        flows: CapitalGrowthFlows, costs: CapitalGrowthCosts
    ) throws {
        guard try returnRate.compared(to: .one.negated()) != .orderedAscending,
            try inflationRate.compared(to: .one.negated()) == .orderedDescending
        else {
            throw DomainValidationError.invalidValue("growth period rates")
        }
        self.date = date
        self.returnRate = returnRate
        self.inflationRate = inflationRate
        self.flows = flows
        self.costs = costs
    }
}

public struct CapitalGrowthFlows: Hashable, Sendable {
    public let beginning: Money
    public let ending: Money
    public init(beginning: Money, ending: Money) throws {
        try beginning.require(currency: ending.currency)
        self.beginning = beginning
        self.ending = ending
    }
}

public struct CapitalGrowthCosts: Hashable, Sendable {
    public let fixedFee: Money
    public let feeRate: ExactRational
    public let taxRateOnPositiveGain: ExactRational
    public init(fixedFee: Money, feeRate: ExactRational, taxRateOnPositiveGain: ExactRational) throws {
        guard !fixedFee.isNegative, !feeRate.isNegative, !taxRateOnPositiveGain.isNegative,
            try feeRate.compared(to: .one) != .orderedDescending,
            try taxRateOnPositiveGain.compared(to: .one) != .orderedDescending
        else {
            throw DomainValidationError.invalidValue("growth costs")
        }
        self.fixedFee = fixedFee
        self.feeRate = feeRate
        self.taxRateOnPositiveGain = taxRateOnPositiveGain
    }
}

public struct CapitalGrowthPoint: Hashable, Sendable {
    public let date: FinancialDate
    public let nominal: ExactQuantity
    public let real: ExactQuantity
    public let fees: ExactQuantity
    public let tax: ExactQuantity
    public let inflationFactor: ExactRational
    public let stateRounded: Bool
}

public struct CapitalGrowthScenario: Hashable, Sendable {
    public let initial: Money
    public let start: FinancialDate
    public let periods: [CapitalGrowthPeriod]
    public let path: [CapitalGrowthPoint]
    public let quantization: DecimalQuantization
}

public enum CapitalGrowthEngine {
    public static func simulate(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        initial: Money, start: FinancialDate, periods: [CapitalGrowthPeriod]
    ) throws -> FinancialCalculationResult<CapitalGrowthScenario> {
        try context.requireCurrent(current)
        guard !initial.isNegative, periods.count <= 4096 else {
            throw DomainValidationError.outOfRange("growth scenario")
        }
        let quantization = try DecimalQuantization(scale: 20, rounding: .halfEven)
        var capital = ExactRational(initial.amount)
        var inflation = ExactRational.one
        var previous = start
        var points: [CapitalGrowthPoint] = []
        for period in periods {
            guard period.date > previous else { throw DomainValidationError.invalidValue("growth date order") }
            try period.flows.beginning.require(currency: initial.currency)
            try period.costs.fixedFee.require(currency: initial.currency)
            let step = try grow(capital: capital, period: period)
            let closing = try step.capital.quantized(using: quantization)
            let grownInflation = try inflation.multiplied(by: .one.adding(period.inflationRate))
                .quantized(using: quantization)
            capital = ExactRational(closing.value)
            inflation = ExactRational(grownInflation.value)
            let unit = NumericUnit.money(initial.currency)
            points.append(
                CapitalGrowthPoint(
                    date: period.date, nominal: ExactQuantity(value: capital, unit: unit),
                    real: ExactQuantity(value: try capital.divided(by: inflation), unit: unit),
                    fees: ExactQuantity(value: step.fees, unit: unit), tax: ExactQuantity(value: step.tax, unit: unit),
                    inflationFactor: inflation,
                    stateRounded: closing.wasRounded || grownInflation.wasRounded))
            previous = period.date
        }
        return try .init(
            context: context, formula: "capital.growth",
            value: CapitalGrowthScenario(
                initial: initial, start: start, periods: periods, path: points,
                quantization: quantization))
    }
    private static func grow(
        capital: ExactRational, period: CapitalGrowthPeriod
    ) throws -> (capital: ExactRational, fees: ExactRational, tax: ExactRational) {
        let opening = try capital.adding(ExactRational(period.flows.beginning.amount))
        guard !opening.isNegative else { throw DomainValidationError.invalidValue("unfunded growth withdrawal") }
        let gross = try opening.multiplied(by: .one.adding(period.returnRate))
        let fees = try gross.multiplied(by: period.costs.feeRate).adding(ExactRational(period.costs.fixedFee.amount))
        let taxable = try gross.subtracting(opening).subtracting(fees)
        let tax = try (taxable.isPositive ? taxable : .zero).multiplied(by: period.costs.taxRateOnPositiveGain)
        let closing = try gross.subtracting(fees).subtracting(tax).adding(ExactRational(period.flows.ending.amount))
        guard !closing.isNegative else { throw DomainValidationError.invalidValue("unfunded growth costs") }
        return (closing, fees, tax)
    }

    public static func compare(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        left: FinancialCalculationResult<CapitalGrowthScenario>,
        right: FinancialCalculationResult<CapitalGrowthScenario>
    ) throws -> FinancialCalculationResult<CapitalGrowthComparison> {
        try context.requireCurrent(current)
        try left.requireCurrent(current)
        try right.requireCurrent(current)
        guard let first = left.value, let second = right.value, left.context == right.context,
            left.context == context, first.initial.currency == second.initial.currency,
            first.start == second.start, first.path.map(\.date) == second.path.map(\.date)
        else {
            return try .init(context: context, formula: "capital.compare", value: nil, gaps: ["unaligned scenarios"])
        }
        let differences = try zip(first.path, second.path).map { try $0.nominal.subtracting($1.nominal) }
        return try .init(
            context: context, formula: "capital.compare",
            value: CapitalGrowthComparison(
                left: first, right: second, nominalDifferences: differences))
    }

}

public struct CapitalGrowthComparison: Hashable, Sendable {
    public let left: CapitalGrowthScenario
    public let right: CapitalGrowthScenario
    public let nominalDifferences: [ExactQuantity]
}
