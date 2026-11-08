public import Foundation
public import VeyrandiCore

/// The person's assumptions for a capital growth scenario. Rates are percents per year; the scenario runs monthly.
public struct NativeCapitalGrowthInput: Hashable, Sendable {
    public var start: Money
    /// Added at the start of each month. A negative amount is a withdrawal.
    public var monthlyContribution: Money
    public var annualReturnPercent: ExactDecimal = .zero
    public var annualInflationPercent: ExactDecimal = .zero
    /// A yearly share of capital, charged monthly.
    public var annualFeePercent: ExactDecimal = .zero
    /// The person's own rate on each month's positive gain; no statutory tax rule applies.
    public var taxPercent: ExactDecimal = .zero
    public var years = 10

    public init(start: Money) {
        self.start = start
        monthlyContribution = Money(.zero, currency: start.currency)
    }
}

public struct NativeCapitalGrowthResult: Hashable, Sendable {
    public let scenario: CapitalGrowthScenario
    public let nominal: ExactQuantity
    /// The nominal value in today's money.
    public let real: ExactQuantity
    /// The starting capital plus every funded contribution, less every funded withdrawal.
    public let contributed: ExactQuantity
    public let fees: ExactQuantity
    public let tax: ExactQuantity
    public var depletion: CapitalGrowthDepletion? { scenario.depletion }
}

/// Runs the capital growth scenario on `CapitalGrowthEngine`. Recorded capital and net worth stay unchanged.
public enum NativeCapitalGrowthProjection {
    public static let years = 1...50

    public static func calculate(
        _ input: NativeCapitalGrowthInput, read: FinancialEngineRead, today: FinancialDate
    ) throws -> NativeCapitalGrowthResult {
        let currency = input.start.currency
        try input.monthlyContribution.require(currency: currency)
        let hundred = ExactDecimal(integer: 100)
        let signed = ExactDecimal(integer: -100)...hundred
        guard years.contains(input.years), !input.start.isNegative,
            signed.contains(input.annualReturnPercent), signed.contains(input.annualInflationPercent),
            (.zero...hundred).contains(input.annualFeePercent), (.zero...hundred).contains(input.taxPercent)
        else { throw DomainValidationError.outOfRange("growth assumptions") }
        let monthly = { (percent: ExactDecimal) in
            try ExactRational(numerator: percent, denominator: ExactDecimal(integer: 1200))
        }
        let zero = Money(.zero, currency: currency)
        let flows = try CapitalGrowthFlows(beginning: input.monthlyContribution, ending: zero)
        let costs = try CapitalGrowthCosts(
            fixedFee: zero, feeRate: monthly(input.annualFeePercent),
            taxRateOnPositiveGain: ExactRational(numerator: input.taxPercent, denominator: hundred))
        let periods = try (1...(input.years * 12)).map { month in
            try CapitalGrowthPeriod(
                date: date(today, adding: month), returnRate: monthly(input.annualReturnPercent),
                inflationRate: monthly(input.annualInflationPercent), flows: flows, costs: costs)
        }
        let context = try FinancialCalculationContext(basis: read.basis, cutoff: today, reportingCurrency: currency)
        guard
            let scenario = try CapitalGrowthEngine.simulate(
                context: context, current: read.basis, initial: input.start, start: today, periods: periods
            ).value
        else { throw DomainValidationError.invalidValue("growth scenario") }
        let start = MoneyCalculations.quantity(input.start)
        let unit = start.unit
        let sum = { (values: [ExactQuantity]) in
            try values.reduce(ExactQuantity(value: .zero, unit: unit)) { try $0.adding($1) }
        }
        let added = try ExactRational(input.monthlyContribution.amount)
            .multiplied(by: ExactRational(ExactDecimal(integer: Int64(scenario.path.count))))
        return .init(
            scenario: scenario, nominal: scenario.path.last?.nominal ?? start,
            real: scenario.path.last?.real ?? start,
            contributed: try start.adding(ExactQuantity(value: added, unit: unit)),
            fees: try sum(scenario.path.map(\.fees)), tax: try sum(scenario.path.map(\.tax)))
    }

    /// The same day a number of months later, or the last day of a shorter month.
    static func date(_ day: FinancialDate, adding months: Int) throws -> FinancialDate {
        let index = day.year * 12 + day.month - 1 + months
        let year = index / 12
        let month = index % 12 + 1
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let first = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? Date()
        let length = calendar.range(of: .day, in: .month, for: first)?.count ?? 28
        return try FinancialDate(year: year, month: month, day: min(day.day, length))
    }
}
