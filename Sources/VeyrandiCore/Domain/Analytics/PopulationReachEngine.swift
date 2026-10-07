public struct StatisticalPopulationCount: Hashable, Sendable {
    public let contract: StatisticalMetricContract
    public let count: RationalInterval
    public let displayQuantum: ExactRational
    public init(
        contract: StatisticalMetricContract, count: RationalInterval, displayQuantum: ExactRational = .one
    ) throws {
        guard !count.lower.isNegative, displayQuantum.isPositive else {
            throw DomainValidationError.invalidValue("population count")
        }
        self.contract = contract
        self.count = count
        self.displayQuantum = displayQuantum
    }
}

public struct PopulationReach: Hashable, Sendable {
    public let population: StatisticalPopulationCount
    public let comparison: StatisticalComparison
    public let exactBounds: RationalInterval
    public let displayBounds: RationalInterval
}

public enum PopulationReachEngine {
    public static func evaluate(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        comparison: FinancialCalculationResult<StatisticalComparison>, population: StatisticalPopulationCount
    ) throws -> FinancialCalculationResult<PopulationReach> {
        try context.requireCurrent(current)
        try comparison.requireCurrent(current)
        guard comparison.context == context else {
            return try .init(
                context: context, formula: "statistics.population", value: nil,
                gaps: ["unmatched calculation context"])
        }
        guard let position = comparison.value else {
            return try .init(
                context: context, formula: "statistics.population", value: nil,
                gaps: comparison.gaps.isEmpty ? ["unavailable statistical comparison"] : comparison.gaps)
        }
        guard population.contract == position.reference else {
            return try .init(
                context: context, formula: "statistics.population", value: nil, gaps: ["unmatched population"])
        }
        let bounds = try RationalInterval(
            lower: population.count.lower.multiplied(by: position.position.below.lower),
            upper: population.count.upper.multiplied(by: position.position.below.upper))
        let scaled = try RationalInterval(
            lower: bounds.lower.divided(by: population.displayQuantum),
            upper: bounds.upper.divided(by: population.displayQuantum))
        let outward = try scaled.quantizedOutward(scale: 0)
        let display = try RationalInterval(
            lower: ExactRational(outward.lower.value).multiplied(by: population.displayQuantum),
            upper: ExactRational(outward.upper.value).multiplied(by: population.displayQuantum))
        return try .init(
            context: context, formula: "statistics.population",
            value: PopulationReach(
                population: population, comparison: position, exactBounds: bounds, displayBounds: display))
    }
}
