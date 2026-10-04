import CostOfLifeCore
import Testing

struct RemainingPlanComparisonTests {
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
