public struct PortfolioReturnPeriod: Hashable, Sendable {
    public let range: FinancialDateRange
    public let opening: Money?
    public let closingBeforeFlow: Money?
    public let externalFlowAfter: Money
    public init(range: FinancialDateRange, opening: Money?, closingBeforeFlow: Money?, externalFlowAfter: Money) {
        self.range = range
        self.opening = opening
        self.closingBeforeFlow = closingBeforeFlow
        self.externalFlowAfter = externalFlowAfter
    }
}

public struct TimeWeightedReturn: Hashable, Sendable {
    public let periods: [PortfolioReturnPeriod]
    public let growthFactors: [ExactRational]
    public let returnRatio: ExactRational
    public let quantization: DecimalQuantization
    public let wasQuantized: Bool
}

public enum PortfolioReturnEngine {
    public static func timeWeighted(
        context: FinancialCalculationContext, current: CalculationReadBasis, periods: [PortfolioReturnPeriod]
    ) throws -> FinancialCalculationResult<TimeWeightedReturn> {
        try context.requireCurrent(current)
        guard !periods.isEmpty, periods.count <= 4096 else {
            throw DomainValidationError.outOfRange("return periods")
        }
        var factors: [ExactRational] = []
        // Exact products of unrelated fractions outgrow the 4096-digit limit after a few hundred periods.
        let quantization = try DecimalQuantization(scale: 20, rounding: .halfEven)
        var growth = ExactRational.one
        var wasQuantized = false
        var prior: PortfolioReturnPeriod?
        // The cutoff check of every period comes before any conversion gap, so a missing rate is reported last.
        var missingRate = false
        for period in periods {
            guard let opening = period.opening, let closing = period.closingBeforeFlow else {
                return try .init(context: context, formula: "portfolio.twr", value: nil, gaps: ["missing valuation"])
            }
            try opening.requirePositive()
            try closing.require(currency: opening.currency)
            try period.externalFlowAfter.require(currency: opening.currency)
            guard !closing.isNegative, period.range.start < period.range.end else {
                throw DomainValidationError.invalidValue("portfolio valuation")
            }
            if let prior { try validateBoundary(prior, next: period, opening: opening) }
            guard period.range.end <= context.cutoff else {
                return try .init(
                    context: context, formula: "portfolio.twr", value: nil, gaps: ["valuation after cutoff"])
            }
            guard let first = try PortfolioReturnExchange.convert(opening, on: period.range.start, context: context),
                let last = try PortfolioReturnExchange.convert(closing, on: period.range.end, context: context)
            else {
                missingRate = true
                prior = period
                continue
            }
            let factor = try last.value.divided(by: first.value)
            factors.append(factor)
            let product = try growth.multiplied(by: factor).quantized(using: quantization)
            wasQuantized = wasQuantized || product.wasRounded
            growth = ExactRational(product.value)
            prior = period
        }
        guard !missingRate else {
            return try .init(context: context, formula: "portfolio.twr", value: nil, gaps: ["valuation FX"])
        }
        return try .init(
            context: context, formula: "portfolio.twr",
            value: TimeWeightedReturn(
                periods: periods, growthFactors: factors, returnRatio: growth.subtracting(.one),
                quantization: quantization, wasQuantized: wasQuantized))
    }

    private static func validateBoundary(
        _ previous: PortfolioReturnPeriod, next: PortfolioReturnPeriod, opening: Money
    ) throws {
        guard previous.range.end == next.range.start, let priorClosing = previous.closingBeforeFlow,
            try priorClosing.adding(previous.externalFlowAfter) == opening
        else {
            throw DomainValidationError.invalidValue("unmatched external flow boundary")
        }
    }
}
