public enum CPIObservationFrequency: String, Hashable, Sendable { case monthly, quarterly, annual }

public struct ConsumerPriceIndex: Hashable, Sendable {
    public let seriesID: String
    public let baseDefinition: String
    public let geography: String
    public let population: String
    public let frequency: CPIObservationFrequency
    public let period: FinancialDateRange
    public let index: ExactRational
    public init(
        seriesID: String, baseDefinition: String, geography: String,
        population: String, frequency: CPIObservationFrequency,
        observation: (period: FinancialDateRange, index: ExactRational)
    ) throws {
        guard !seriesID.isEmpty, !baseDefinition.isEmpty, !geography.isEmpty, !population.isEmpty,
            observation.index.isPositive
        else { throw DomainValidationError.invalidValue("CPI contract") }
        self.seriesID = seriesID
        self.baseDefinition = baseDefinition
        self.geography = geography
        self.population = population
        self.frequency = frequency
        period = observation.period
        index = observation.index
    }
}

public struct PurchasingPowerFactor: Hashable, Sendable {
    public let currency: Currency
    public let purpose: String
    public let geography: String
    public let benchmarkYear: Int
    public let localPerInternational: ExactRational
    public init(
        currency: Currency, purpose: String, geography: String,
        benchmarkYear: Int, localPerInternational: ExactRational
    ) throws {
        guard !purpose.isEmpty, !geography.isEmpty, (1...9999).contains(benchmarkYear),
            localPerInternational.isPositive
        else { throw DomainValidationError.invalidValue("PPP contract") }
        self.currency = currency
        self.purpose = purpose
        self.geography = geography
        self.benchmarkYear = benchmarkYear
        self.localPerInternational = localPerInternational
    }
}

public struct PriceAlignedAmount: Hashable, Sendable {
    public let original: Money
    public let base: ConsumerPriceIndex
    public let target: ConsumerPriceIndex
    public let amount: ExactQuantity
}

public enum PriceAlignmentEngine {
    public static func cpi(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        amount: Money, base: ConsumerPriceIndex, target: ConsumerPriceIndex
    ) throws -> FinancialCalculationResult<PriceAlignedAmount> {
        try context.requireCurrent(current)
        guard base.seriesID == target.seriesID, base.baseDefinition == target.baseDefinition,
            base.geography == target.geography, base.population == target.population,
            base.frequency == target.frequency
        else {
            return try .init(context: context, formula: "price.cpi", value: nil, gaps: ["incompatible CPI"])
        }
        guard base.period.end <= context.cutoff, target.period.end <= context.cutoff else {
            return try .init(context: context, formula: "price.cpi", value: nil, gaps: ["CPI after cutoff"])
        }
        return try .init(
            context: context, formula: "price.cpi",
            value: PriceAlignedAmount(
                original: amount, base: base, target: target,
                amount: MoneyCalculations.quantity(amount).scaled(by: target.index.divided(by: base.index))))
    }

    public static func ppp(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        amount: Money, factor: PurchasingPowerFactor, requiredPurpose: String
    ) throws -> FinancialCalculationResult<PurchasingPowerAmount> {
        try context.requireCurrent(current)
        try amount.require(currency: factor.currency)
        guard factor.purpose == requiredPurpose else {
            return try .init(context: context, formula: "price.ppp", value: nil, gaps: ["PPP purpose"])
        }
        guard factor.benchmarkYear <= context.cutoff.year else {
            return try .init(context: context, formula: "price.ppp", value: nil, gaps: ["PPP after cutoff"])
        }
        let unit = try CountUnit(identifier: "international:" + factor.purpose + ":" + String(factor.benchmarkYear))
        return try .init(
            context: context, formula: "price.ppp",
            value: PurchasingPowerAmount(
                original: amount, factor: factor,
                international: ExactQuantity(
                    value: ExactRational(amount.amount).divided(by: factor.localPerInternational), unit: .count(unit))))
    }
}

public struct PurchasingPowerAmount: Hashable, Sendable {
    public let original: Money
    public let factor: PurchasingPowerFactor
    public let international: ExactQuantity
}
