import Testing
import VeyrandiCore

struct PlanCostIncludedChildTests {
    private func decimal(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    private func money(_ text: String) throws -> Money { try Money(text, currency: .usd) }

    private func trashed(_ metadata: RecordMetadata) throws -> RecordMetadata {
        try RecordMetadata.fixture(
            spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: .trashed(removedAt: metadata.createdAt))
    }

    /// A cost of the fixture variant. `estimate` is low, target, high; `parent` makes it an included child.
    private func cost(
        _ fixture: RemainingPlanFixture, _ name: String, kind: CostKind = .item, price: String? = nil,
        estimate: (low: String, target: String, high: String)? = nil, includedIn parent: CostComponent? = nil,
        metadata: RecordMetadata? = nil
    ) throws -> CostComponent {
        let space = fixture.finance.metadata.spaceID
        return try CostComponent(
            metadata: metadata ?? fixture.finance.metadata, variant: .init(spaceID: space, id: fixture.variant.id),
            definition: .init(
                name: name, kind: kind, parent: parent.map { .init(spaceID: space, id: $0.id) },
                pricing: .init(
                    unitPrice: price.map { try money($0) },
                    estimate: estimate.map {
                        try EstimateRange(low: money($0.low), target: money($0.target), high: money($0.high))
                    } ?? EstimateRange(), includedInParent: parent != nil)))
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

    private func bounds(_ range: ExactEstimateRange?) -> [ExactRational?] {
        [range?.low?.value, range?.target?.value, range?.high?.value]
    }

    @Test func includedDeliveryWithoutPriceAddsNoGapButAnIncludedDepositDoes() throws {
        let fixture = try RemainingPlanFixture()
        let item = try cost(fixture, "Item", price: "100")
        let delivery = try cost(fixture, "Delivery", kind: .delivery, includedIn: item)
        let plain = try evaluate(fixture, [item, delivery])
        #expect(plain.gaps.isEmpty)
        #expect(plain.value?.cash.target?.value == (try decimal("100")))

        let deposit = try cost(fixture, "Deposit", kind: .deposit, includedIn: item)
        let withDeposit = try evaluate(fixture, [item, deposit])
        #expect(withDeposit.gaps == ["unknown plan cost \(deposit.id.rawValue)"])
        #expect(withDeposit.value?.consumed.target == nil)
        #expect(withDeposit.value?.refundable.target == nil)
    }

    @Test func taxBaseOfAParentAndItsIncludedChildCountsTheChildOnce() throws {
        let fixture = try RemainingPlanFixture()
        let package = try cost(fixture, "Package", price: "100")
        let delivery = try cost(fixture, "Delivery", kind: .delivery, price: "30", includedIn: package)
        let tax = try cost(fixture, "Tax", kind: .tax)
        let rule = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: [package.id, delivery.id])
        let result = try evaluate(fixture, [package, delivery, tax], tax: [tax.id: rule])
        let value = try #require(result.value)
        #expect(value.components[tax.id]?.target?.value == (try decimal("20")))
        #expect(value.cash.target?.value == (try decimal("120")))
        #expect(result.gaps.isEmpty)
    }

    @Test func taxBaseOfAnIncludedChildAloneUsesTheChildPrice() throws {
        let fixture = try RemainingPlanFixture()
        let package = try cost(fixture, "Package", price: "100")
        let delivery = try cost(fixture, "Delivery", kind: .delivery, price: "30", includedIn: package)
        let tax = try cost(fixture, "Tax", kind: .tax)
        let rule = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: [delivery.id])
        let value = try #require(try evaluate(fixture, [package, delivery, tax], tax: [tax.id: rule]).value)
        #expect(value.components[tax.id]?.target?.value == (try decimal("6")))
    }

    @Test func includedTaxKeepsTheStatedBaseAmountAndStaysOutOfTheTotals() throws {
        let fixture = try RemainingPlanFixture()
        let item = try cost(fixture, "Item", price: "100")
        let tax = try cost(fixture, "Tax", kind: .tax)
        let rule = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: [item.id], included: true)
        let value = try #require(try evaluate(fixture, [item, tax], tax: [tax.id: rule]).value)
        #expect(value.components[tax.id]?.target?.value == (try decimal("20")))
        #expect(value.cash.target?.value == (try decimal("100")))
        #expect(!value.additive.contains(tax.id))
    }

    @Test func includedDepositSubtractsAsAnIntervalFromTheItem() throws {
        let fixture = try RemainingPlanFixture()
        let item = try cost(fixture, "Item", price: "100")
        let deposit = try cost(
            fixture, "Deposit", kind: .deposit, estimate: ("10", "30", "50"), includedIn: item)
        let value = try #require(try evaluate(fixture, [item, deposit]).value)
        #expect(bounds(value.consumed) == (try ["50", "70", "90"].map { try decimal($0) }))
        #expect(bounds(value.refundable) == (try ["10", "30", "50"].map { try decimal($0) }))
        #expect(value.cash.target?.value == (try decimal("100")))
    }

    @Test func includedChildLargerThanItsParentIsRejected() throws {
        let fixture = try RemainingPlanFixture()
        let item = try cost(fixture, "Item", price: "100")
        let deposit = try cost(fixture, "Deposit", kind: .deposit, price: "150", includedIn: item)
        #expect(throws: DomainValidationError.invalidValue("included cost exceeds parent")) {
            try evaluate(fixture, [item, deposit])
        }
        let delivery = try cost(fixture, "Delivery", kind: .delivery, price: "150", includedIn: item)
        #expect(throws: DomainValidationError.invalidValue("included cost exceeds parent")) {
            try evaluate(fixture, [item, delivery])
        }
        let highOnly = try cost(
            fixture, "Deposit range", kind: .deposit, estimate: ("10", "30", "130"), includedIn: item)
        #expect(throws: DomainValidationError.invalidValue("included cost exceeds parent")) {
            try evaluate(fixture, [item, highOnly])
        }
    }

    @Test func includedDepositUnderADroppedMiddleAncestorGapsWithoutThrowing() throws {
        let fixture = try RemainingPlanFixture()
        let root = try cost(fixture, "Root", price: "200", metadata: trashed(fixture.finance.metadata))
        let middle = try cost(fixture, "Middle", price: "100", includedIn: root)
        let deposit = try cost(fixture, "Deposit", kind: .deposit, price: "20", includedIn: middle)
        let result = try evaluate(fixture, [root, middle, deposit])
        let value = try #require(result.value)
        #expect(result.gaps.contains("included cost missing parent \(middle.id.rawValue)"))
        #expect(result.gaps.contains("included cost missing parent \(deposit.id.rawValue)"))
        #expect(value.components[middle.id] == nil)
        #expect(value.components[deposit.id] == nil)
        #expect(value.consumed.target?.value == .zero)
        #expect(value.refundable.target?.value == .zero)
    }
}
