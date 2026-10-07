import Testing
import VeyrandiCore

struct RemainingPlanComparisonTests {
    private typealias Estimate = FinancialCalculationResult<PlanCostCalculation>
    @Test func comparisonDifferencePreservesConservativeRangeBounds() throws {
        let fixture = try RemainingPlanFixture()
        let horizon = try FinancialDateRange(start: fixture.finance.day, end: fixture.finance.day)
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
            return try fixture.estimate([cost], horizon: horizon)
        }
        let basis = try PlanComparisonBasis(horizon: horizon, includedCosts: [.item])
        let result = try PlanComparisonEngine.compare(
            estimate("100", "200", "300"), estimate("50", "190", "400"),
            basis: basis, current: fixture.finance.basis)
        #expect(result.value?.low?.value == ExactRational(try ExactDecimal("-300")))
        #expect(result.value?.target?.value == ExactRational(try ExactDecimal("10")))
        #expect(result.value?.high?.value == ExactRational(try ExactDecimal("250")))
    }

    @Test func comparisonUsesOnlyAlignedIncludedCosts() throws {
        let fixture = try RemainingPlanFixture()
        let common = try fixture.cost("Item", price: "100")
        let first = try fixture.cost("Fee one", price: "20", kind: .fee)
        let second = try fixture.cost("Fee two", price: "50", kind: .fee)
        let horizon = try FinancialDateRange(start: fixture.finance.day, end: fixture.finance.day)
        let left = try fixture.estimate([common, first], horizon: horizon)
        let right = try fixture.estimate([common, second], horizon: horizon)
        let basis = try PlanComparisonBasis(horizon: horizon, includedCosts: [.item])
        let result = try PlanComparisonEngine.compare(
            left, right, basis: basis, current: fixture.finance.basis)
        #expect(result.value?.target?.value == .zero)
    }
    @Test func differingExchangePolicyCannotCombinePlans() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Known", price: "100")
        let horizon = try FinancialDateRange(start: fixture.finance.day, end: fixture.finance.day)
        let left = try fixture.estimate([cost], horizon: horizon)
        let policy = try ExchangeSelectionPolicy(maximumAgeDays: 3)
        let right = try FinancialCalculationResult(
            context: left.context.applying(exchangePolicy: policy), formula: left.formula, value: left.value)
        let basis = try PlanComparisonBasis(horizon: horizon, includedCosts: [.item])
        #expect(throws: DomainValidationError.conflict) {
            try PlanComparisonEngine.compare(left, right, basis: basis, current: fixture.finance.basis)
        }
    }

    @Test func calculationsOfDifferentOrAbsentHorizonsCannotBeCompared() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Item", price: "100")
        let day = fixture.finance.day
        let january = try FinancialDateRange(start: day, end: day)
        let later = try FinancialDateRange(start: day, end: day.adding(days: 1))
        let basis = try PlanComparisonBasis(horizon: january, includedCosts: [.item])
        let same = try fixture.estimate([cost], horizon: january)
        let result = try PlanComparisonEngine.compare(
            same, same, basis: basis, current: fixture.finance.basis)
        #expect(result.value?.target?.value == .zero)
        for (left, right) in [
            (same, try fixture.estimate([cost], horizon: later)),
            (try fixture.estimate([cost], horizon: later), same),
            (same, try fixture.estimate([cost])),
            (try fixture.estimate([cost]), same),
        ] {
            #expect(throws: DomainValidationError.invalidValue("incompatible plan comparison")) {
                try PlanComparisonEngine.compare(
                    left, right, basis: basis, current: fixture.finance.basis)
            }
        }
    }

    @Test func gapOfAnExcludedCostKindDoesNotReachTheComparison() throws {
        let fixture = try RemainingPlanFixture()
        let day = fixture.finance.day
        let horizon = try FinancialDateRange(start: day, end: day)
        let item = try fixture.cost("Item", price: "100")
        let unpricedFee = try fixture.cost("Fee", price: nil, kind: .fee)
        let left = try fixture.estimate([item, unpricedFee], horizon: horizon)
        let right = try fixture.estimate([item], horizon: horizon)
        #expect(left.gaps.count == 1)
        let itemsOnly = try PlanComparisonBasis(horizon: horizon, includedCosts: [.item])
        let items = try PlanComparisonEngine.compare(
            left, right, basis: itemsOnly, current: fixture.finance.basis)
        #expect(items.gaps.isEmpty)
        #expect(items.value?.target?.value == .zero)
        let withFees = try PlanComparisonBasis(horizon: horizon, includedCosts: [.item, .fee])
        let fees = try PlanComparisonEngine.compare(
            left, right, basis: withFees, current: fixture.finance.basis)
        #expect(fees.gaps == left.gaps)
    }

    @Test func comparisonBasisWithoutAnyCostKindIsRejected() throws {
        let fixture = try RemainingPlanFixture()
        let day = fixture.finance.day
        let horizon = try FinancialDateRange(start: day, end: day)
        #expect(throws: DomainValidationError.invalidValue("plan comparison scope")) {
            try PlanComparisonBasis(horizon: horizon, includedCosts: [])
        }
    }
}
