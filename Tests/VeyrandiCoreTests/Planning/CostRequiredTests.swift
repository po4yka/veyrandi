import Testing
import VeyrandiCore

/// `required` decides completion only; an optional cost stays in the totals, so an unknown price keeps them unknown.
struct CostRequiredTests {
    @Test func optionalComponentWithoutAPriceKeepsTheTotalsUnknown() throws {
        let fixture = try RemainingPlanFixture()
        let known = try fixture.cost("Known", price: "100")
        let optional = try CostComponent(
            metadata: fixture.finance.metadata,
            variant: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.variant.id),
            definition: .init(
                name: "Optional extra", kind: .item, required: false, pricing: .init(estimate: EstimateRange())))
        let result = try fixture.estimate([known, optional])
        #expect(result.gaps.contains("unknown plan cost \(optional.id.rawValue)"))
        #expect(result.value?.cash.target == nil)
    }

    @Test func pricedOptionalComponentIsPartOfTheTotals() throws {
        let fixture = try RemainingPlanFixture()
        let known = try fixture.cost("Known", price: "100")
        let optional = try CostComponent(
            metadata: fixture.finance.metadata,
            variant: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.variant.id),
            definition: .init(
                name: "Optional extra", kind: .item, required: false,
                pricing: .init(unitPrice: Money("25", currency: .usd), estimate: EstimateRange())))
        let result = try fixture.estimate([known, optional])
        #expect(result.gaps.isEmpty)
        #expect(result.value?.cash.target?.value == ExactRational(try ExactDecimal("125")))
    }
}
