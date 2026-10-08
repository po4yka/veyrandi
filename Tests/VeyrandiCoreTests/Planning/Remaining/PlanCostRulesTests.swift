import Testing
import VeyrandiCore

struct PlanCostRulesTests {
    private func decimal(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    private func trashed(_ metadata: RecordMetadata) throws -> RecordMetadata {
        try RecordMetadata.fixture(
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
    private func taxEstimate(
        _ fixture: RemainingPlanFixture, base: [CostComponent], tax: CostComponent,
        components: [CostComponent], variants: [PlanVariant]? = nil
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        let rule = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: Set(base.map(\.id)))
        return try evaluate(
            fixture,
            .init(
                plan: fixture.plan, variants: variants ?? [fixture.variant], selected: [fixture.variant.id],
                components: components, tax: [tax.id: rule]))
    }

    @Test func taxBaseOfAnIncludedChildWithATrashedParentIsUnknownNotAnError() throws {
        let fixture = try RemainingPlanFixture()
        let metadata = fixture.finance.metadata
        let parent = try CostComponent(
            metadata: trashed(metadata), variant: .init(spaceID: metadata.spaceID, id: fixture.variant.id),
            definition: .init(
                name: "Package", kind: .item,
                pricing: .init(unitPrice: Money("100", currency: .usd), estimate: EstimateRange())))
        let child = try CostComponent(
            metadata: metadata, variant: parent.variant,
            definition: .init(
                name: "Included", kind: .item, parent: .init(spaceID: metadata.spaceID, id: parent.id),
                pricing: .init(
                    unitPrice: Money("30", currency: .usd), estimate: EstimateRange(), includedInParent: true)))
        let tax = try fixture.cost("Tax", price: nil, kind: .tax)
        let result = try taxEstimate(fixture, base: [child], tax: tax, components: [parent, child, tax])
        let value = try #require(result.value)
        #expect(value.components[tax.id]?.target == nil)
        #expect(value.components[tax.id]?.low == nil)
        #expect(value.cash.target == nil)
        #expect(result.gaps.contains("unknown tax base \(tax.id.rawValue)"))
        #expect(result.gaps.contains("included cost missing parent \(child.id.rawValue)"))
    }

    @Test func taxBaseOutsideTheInputComponentsIsRejected() throws {
        let fixture = try RemainingPlanFixture()
        let item = try fixture.cost("Item", price: "100")
        let tax = try fixture.cost("Tax", price: nil, kind: .tax)
        let stranger = try fixture.cost("Stranger", price: "10")
        #expect(throws: DomainValidationError.missingReference("tax base")) {
            try taxEstimate(fixture, base: [stranger], tax: tax, components: [item, tax])
        }
    }

    @Test func taxBaseOfATrashedComponentIsUnknown() throws {
        let fixture = try RemainingPlanFixture()
        let metadata = fixture.finance.metadata
        let item = try fixture.cost("Item", price: "100")
        let gone = try CostComponent(
            metadata: trashed(metadata), variant: item.variant,
            definition: .init(
                name: "Gone", kind: .item,
                pricing: .init(unitPrice: Money("50", currency: .usd), estimate: EstimateRange())))
        let tax = try fixture.cost("Tax", price: nil, kind: .tax)
        let result = try taxEstimate(fixture, base: [item, gone], tax: tax, components: [item, gone, tax])
        let value = try #require(result.value)
        #expect(value.components[tax.id]?.target == nil)
        #expect(value.cash.target == nil)
        #expect(result.gaps.contains("unknown tax base \(tax.id.rawValue)"))
    }

    @Test func taxBaseOfAnUnselectedVariantIsUnknown() throws {
        let fixture = try RemainingPlanFixture()
        let metadata = fixture.finance.metadata
        let other = try PlanVariant(metadata: metadata, plan: fixture.variant.plan, name: "Unselected")
        let item = try fixture.cost("Item", price: "100")
        let elsewhere = try CostComponent(
            metadata: metadata, variant: .init(spaceID: metadata.spaceID, id: other.id),
            definition: .init(
                name: "Elsewhere", kind: .item,
                pricing: .init(unitPrice: Money("50", currency: .usd), estimate: EstimateRange())))
        let tax = try fixture.cost("Tax", price: nil, kind: .tax)
        let result = try taxEstimate(
            fixture, base: [item, elsewhere], tax: tax, components: [item, elsewhere, tax],
            variants: [fixture.variant, other])
        let value = try #require(result.value)
        #expect(value.components[tax.id]?.target == nil)
        #expect(result.gaps.contains("unknown tax base \(tax.id.rawValue)"))
    }

    @Test func taxOnAnUnavailableTaxIsUnknownAndCyclesStillThrow() throws {
        let fixture = try RemainingPlanFixture()
        let metadata = fixture.finance.metadata
        let gone = try CostComponent(
            metadata: trashed(metadata), variant: .init(spaceID: metadata.spaceID, id: fixture.variant.id),
            definition: .init(
                name: "Gone", kind: .item,
                pricing: .init(unitPrice: Money("50", currency: .usd), estimate: EstimateRange())))
        let first = try fixture.cost("Tax", price: nil, kind: .tax)
        let second = try fixture.cost("Tax on tax", price: nil, kind: .tax)
        let rate = try ExactDecimal("0.1")
        let chain = try evaluate(
            fixture,
            .init(
                plan: fixture.plan, variants: [fixture.variant], selected: [fixture.variant.id],
                components: [gone, first, second],
                tax: [
                    first.id: PlanTaxBasis(rate: rate, components: [gone.id]),
                    second.id: PlanTaxBasis(rate: rate, components: [first.id]),
                ]))
        #expect(chain.value?.components[second.id]?.target == nil)
        #expect(chain.value?.cash.target == nil)
        #expect(throws: DomainValidationError.invalidValue("tax dependency cycle")) {
            try evaluate(
                fixture,
                .init(
                    plan: fixture.plan, variants: [fixture.variant], selected: [fixture.variant.id],
                    components: [first, second],
                    tax: [
                        first.id: PlanTaxBasis(rate: rate, components: [second.id]),
                        second.id: PlanTaxBasis(rate: rate, components: [first.id]),
                    ]))
        }
    }

    @Test func trashedSelectedVariantFailsOnlyAnEffectivePlan() throws {
        let fixture = try RemainingPlanFixture()
        let metadata = fixture.finance.metadata
        let variant = try PlanVariant(
            id: fixture.variant.id, metadata: trashed(metadata), plan: fixture.variant.plan, name: "Selected")
        let cost = try fixture.cost("Item", price: "100")
        let inactive = try PlannedSpending(
            id: fixture.plan.id, metadata: trashed(metadata), definition: fixture.plan.definition)
        let result = try evaluate(
            fixture, .init(plan: inactive, variants: [variant], selected: [variant.id], components: [cost]))
        #expect(result.value == nil)
        #expect(result.gaps == ["inactive plan"])
        #expect(throws: DomainValidationError.invalidState("selected variant")) {
            try evaluate(
                fixture, .init(plan: fixture.plan, variants: [variant], selected: [variant.id], components: [cost]))
        }
    }

    @Test func componentsOfATrashedDescendantPlanAddNothing() throws {
        let fixture = try RemainingPlanFixture()
        let metadata = fixture.finance.metadata
        let space = metadata.spaceID
        let own = try fixture.cost("Own", price: "50")
        func descendant(
            _ name: String, status: PlanStatus, metadata: RecordMetadata, kind: CostKind, price: String
        ) throws -> (plan: PlannedSpending, variant: PlanVariant, cost: CostComponent) {
            let plan = try PlannedSpending(
                metadata: metadata,
                definition: .init(
                    name: name, kind: .purchase, status: status, parent: .init(spaceID: space, id: fixture.plan.id)))
            let variant = try PlanVariant(
                metadata: fixture.finance.metadata, plan: .init(spaceID: space, id: plan.id), name: name)
            let cost = try CostComponent(
                metadata: fixture.finance.metadata, variant: .init(spaceID: space, id: variant.id),
                definition: .init(
                    name: name, kind: kind,
                    pricing: .init(unitPrice: Money(price, currency: .usd), estimate: EstimateRange())))
            return (plan, variant, cost)
        }
        let gone = try descendant("Trashed", status: .active, metadata: trashed(metadata), kind: .item, price: "100")
        let goneDeposit = try descendant(
            "Trashed deposit", status: .active, metadata: trashed(metadata), kind: .deposit, price: "20")
        let cancelled = try descendant("Cancelled", status: .cancelled, metadata: metadata, kind: .item, price: "70")
        var input = PlanCostInput(
            plan: fixture.plan,
            variants: [fixture.variant, gone.variant, goneDeposit.variant, cancelled.variant],
            selected: [fixture.variant.id, gone.variant.id, goneDeposit.variant.id, cancelled.variant.id],
            components: [own, gone.cost, goneDeposit.cost, cancelled.cost])
        input.descendants = [gone.plan, goneDeposit.plan, cancelled.plan]
        let value = try #require(try evaluate(fixture, input).value)
        #expect(value.cash.target?.value == (try decimal("120")))
        #expect(value.consumed.target?.value == (try decimal("120")))
        #expect(value.refundable.target?.value == .zero)
        #expect(value.intentCash.target?.value == (try decimal("50")))
        #expect(value.components[gone.cost.id] == nil)
        #expect(value.components[goneDeposit.cost.id] == nil)
        #expect(value.components[cancelled.cost.id]?.target?.value == (try decimal("70")))
    }

}
