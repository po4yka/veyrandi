import CostOfLifeCore
import Testing

struct RemainingPlanComparisonTests {
    private typealias Estimate = FinancialCalculationResult<PlanCostCalculation>
    @Test func comparisonDifferencePreservesConservativeRangeBounds() throws {
        let fixture = try RemainingPlanFixture()
        func estimate(_ low: String, _ target: String, _ high: String) throws -> Estimate {
            let cost = try CostComponent(
                metadata: fixture.finance.metadata,
                variant: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.variant.id),
                definition: .init(
                    name: "Range", kind: .item,
                    pricing: .init(
                        estimate: .init(
                            low: Money(low, currency: .usd), target: Money(target, currency: .usd),
                            high: Money(high, currency: .usd)))))
            return try fixture.estimate([cost])
        }
        let basis = PlanComparisonBasis(
            horizon: try .init(start: fixture.finance.day, end: fixture.finance.day), includedCosts: [.item])
        let result = try PlanComparisonEngine.compare(
            estimate("100", "200", "300"), estimate("50", "190", "400"),
            bases: [basis, basis], current: fixture.finance.basis)
        #expect(result.value?.low?.value == ExactRational(try ExactDecimal("-300")))
        #expect(result.value?.target?.value == ExactRational(try ExactDecimal("10")))
        #expect(result.value?.high?.value == ExactRational(try ExactDecimal("250")))
    }

    @Test func comparisonUsesOnlyAlignedIncludedCosts() throws {
        let fixture = try RemainingPlanFixture()
        let common = try fixture.cost("Item", price: "100")
        let first = try fixture.cost("Fee one", price: "20", kind: .fee)
        let second = try fixture.cost("Fee two", price: "50", kind: .fee)
        let left = try fixture.estimate([common, first])
        let right = try fixture.estimate([common, second])
        let basis = PlanComparisonBasis(
            horizon: try .init(start: fixture.finance.day, end: fixture.finance.day),
            includedCosts: [.item])
        let result = try PlanComparisonEngine.compare(
            left, right, bases: [basis, basis], current: fixture.finance.basis)
        #expect(result.value?.target?.value == .zero)
    }
    @Test func differingExchangePolicyCannotCombinePlans() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Known", price: "100")
        let left = try fixture.estimate([cost])
        let policy = try ExchangeSelectionPolicy(maximumAgeDays: 3)
        let right = try FinancialCalculationResult(
            context: left.context.applying(exchangePolicy: policy), formula: left.formula, value: left.value)
        let basis = PlanComparisonBasis(
            horizon: try .init(start: fixture.finance.day, end: fixture.finance.day), includedCosts: [.item])
        #expect(throws: DomainValidationError.conflict) {
            try PlanComparisonEngine.compare(left, right, bases: [basis, basis], current: fixture.finance.basis)
        }
    }

}
