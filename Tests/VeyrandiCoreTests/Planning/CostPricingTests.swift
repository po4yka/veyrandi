import Testing
import VeyrandiCore

struct CostPricingTests {
    @Test func quantityWithoutAUnitPriceIsRejected() throws {
        #expect(throws: DomainValidationError.invalidValue("cost quantity without unit price")) {
            try CostPricing(quantity: ExactDecimal("3"), estimate: EstimateRange())
        }
    }

    @Test func unitPriceWithAnEstimateRangeIsRejected() throws {
        let estimate = try EstimateRange(target: Money("80", currency: .usd))
        #expect(throws: DomainValidationError.invalidValue("cost unit price with estimate")) {
            try CostPricing(unitPrice: Money("100", currency: .usd), estimate: estimate)
        }
    }

    @Test func unitPriceAloneMeansQuantityOne() throws {
        let fixture = try RemainingPlanFixture()
        let result = try fixture.estimate([fixture.cost("Single", price: "10")])
        let ten = ExactRational(try ExactDecimal("10"))
        #expect(result.value?.cash.target?.value == ten)
    }

    @Test func quantityScalesLowTargetAndHigh() throws {
        let fixture = try RemainingPlanFixture()
        let result = try fixture.estimate([fixture.cost("Triple", price: "10", quantity: "3")])
        let thirty = ExactRational(try ExactDecimal("30"))
        #expect(result.value?.cash.low?.value == thirty)
        #expect(result.value?.cash.target?.value == thirty)
        #expect(result.value?.cash.high?.value == thirty)
    }

    @Test func estimateAloneStillPricesTheComponent() throws {
        let pricing = try CostPricing(estimate: EstimateRange(target: Money("80", currency: .usd)))
        #expect(pricing.quantity == nil && pricing.unitPrice == nil)
    }
}
