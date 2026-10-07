import Testing
import VeyrandiCore

struct PlanCostRulesTests {
    private func decimal(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    private func trashed(_ metadata: RecordMetadata) throws -> RecordMetadata {
        try RecordMetadata(
            spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: .trashed(removedAt: metadata.createdAt))
    }

    private func evaluate(
        _ fixture: RemainingPlanFixture, _ input: PlanCostInput
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        try PlanCostEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
    }

    @Test func planWithoutASelectedVariantHasNoValue() throws {
        let fixture = try RemainingPlanFixture()
        let other = try PlanVariant(metadata: fixture.finance.metadata, plan: fixture.variant.plan, name: "Other")
        let cost = try fixture.cost("Item", price: "100")
        let result = try evaluate(
            fixture,
            .init(plan: fixture.plan, variants: [fixture.variant, other], selected: [], components: [cost]))
        #expect(result.value == nil)
        #expect(result.gaps == ["no selected variant"])
        let known = try fixture.estimate([])
        #expect(known.value?.cash.target?.value == .zero)
        #expect(known.gaps.isEmpty)
    }

    @Test func optionalSelectedComponentCountsInEveryTotal() throws {
        let fixture = try RemainingPlanFixture()
        let required = try fixture.cost("Required", price: "100")
        let optional = try CostComponent(
            metadata: fixture.finance.metadata, variant: required.variant,
            definition: .init(
                name: "Optional", kind: .item, required: false,
                pricing: .init(unitPrice: Money("50", currency: .usd), estimate: EstimateRange())))
        let result = try fixture.estimate([required, optional])
        #expect(result.value?.cash.target?.value == (try decimal("150")))
        #expect(result.value?.consumed.target?.value == (try decimal("150")))
        #expect(result.value?.intentCash.target?.value == (try decimal("150")))
        #expect(result.value?.additive.contains(optional.id) == true)
    }
}
