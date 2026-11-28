import Testing
import VeyrandiCore

struct PlanCostTaxAndDepositTests {
    private func decimal(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    private func cost(
        _ fixture: RemainingPlanFixture, _ name: String, kind: CostKind = .item, price: String? = nil,
        includedIn parent: CostComponent? = nil
    ) throws -> CostComponent {
        let space = fixture.finance.metadata.spaceID
        return try CostComponent(
            metadata: fixture.finance.metadata, variant: .init(spaceID: space, id: fixture.variant.id),
            definition: .init(
                name: name, kind: kind, parent: parent.map { .init(spaceID: space, id: $0.id) },
                pricing: .init(
                    unitPrice: price.map { try Money($0, currency: .usd) }, estimate: EstimateRange(),
                    includedInParent: parent != nil)))
    }

    private func evaluate(
        _ fixture: RemainingPlanFixture, _ costs: [CostComponent], tax: [EntityID<CostComponent>: PlanTaxBasis] = [:]
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        try PlanCostEngine.evaluate(
            .init(
                plan: fixture.plan, variants: [fixture.variant], selected: [fixture.variant.id], components: costs,
                tax: tax),
            context: fixture.context, current: fixture.finance.basis)
    }

    @Test func taxRuleOnANonTaxCostIsRejected() throws {
        let fixture = try RemainingPlanFixture()
        let item = try cost(fixture, "Item", price: "100")
        let other = try cost(fixture, "Other", price: "10")
        let rule = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: [other.id])
        #expect(throws: DomainValidationError.invalidValue("plan tax references")) {
            try evaluate(fixture, [item, other], tax: [item.id: rule])
        }
    }

    @Test func taxIncludedInItsParentAddsNoCash() throws {
        let fixture = try RemainingPlanFixture()
        let package = try cost(fixture, "Package", price: "100")
        let tax = try cost(fixture, "Tax", kind: .tax, includedIn: package)
        let rule = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: [package.id])
        let result = try evaluate(fixture, [package, tax], tax: [tax.id: rule])
        let value = try #require(result.value)
        #expect(value.components[tax.id]?.target?.value == (try decimal("20")))
        #expect(value.cash.target?.value == (try decimal("100")))
        #expect(result.gaps.isEmpty)
    }

    @Test func itemIncludedInADepositMovesFromRefundableToConsumed() throws {
        let fixture = try RemainingPlanFixture()
        let deposit = try cost(fixture, "Deposit", kind: .deposit, price: "100")
        let item = try cost(fixture, "Cleaning", price: "30", includedIn: deposit)
        let value = try #require(try evaluate(fixture, [deposit, item]).value)
        #expect(value.consumed.target?.value == (try decimal("30")))
        #expect(value.refundable.target?.value == (try decimal("70")))
    }
}
