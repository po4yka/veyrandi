import Foundation
import Testing
import VeyrandiCore

@Suite struct ShoppingCalculationTests {
    @Test func quantityDiscountAndTaxUseOneExactBasis() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let itemID = EntityID<ShoppingItem>()
        let list = try ShoppingList(
            metadata: base.metadata, name: "Synthetic basket",
            items: [.init(spaceID: base.metadata.spaceID, id: itemID)])
        let item = try ShoppingItem(
            id: itemID, metadata: base.metadata, list: .init(spaceID: base.metadata.spaceID, id: list.id),
            definition: ShoppingItemDefinition(
                name: "Two items",
                pricing: ShoppingPricing(
                    quantity: ExactDecimal("2"), unitName: "piece", unitPrice: Money("10", currency: .usd),
                    discount: Money("2", currency: .usd), userTaxRate: ExactDecimal("0.1")), checked: true))
        let read = ShoppingCalculationRead(context: context, list: list, items: [item])
        let result = try LifeCalculationEngine.shopping(read, currentReadBasis: base.basis)
        #expect(result.value?.total.value == (try ExactRational(ExactDecimal("19.8"))))
        #expect(result.value?.checkedTotal.value == (try ExactRational(ExactDecimal("19.8"))))
        #expect(result.coverage == .complete)
    }

    // F808
    private struct Basket {
        let base: FinancialEngineFixture
        let checked: ShoppingItem
        let unchecked: ShoppingItem
        let trashed: ShoppingItem
        let priceless: ShoppingItem
        let foreign: ShoppingItem
        let listID: EntityID<ShoppingList>

        init() throws {
            base = try FinancialEngineFixture()
            let space = base.metadata.spaceID
            listID = EntityID<ShoppingList>()
            let listReference = ScopedReference<ShoppingList>(spaceID: space, id: listID)
            func item(
                _ name: String, metadata: RecordMetadata, pricing: ShoppingPricing, checked: Bool
            ) throws -> ShoppingItem {
                try ShoppingItem(
                    metadata: metadata, list: listReference,
                    definition: ShoppingItemDefinition(name: name, pricing: pricing, checked: checked))
            }
            checked = try item(
                "Checked", metadata: base.metadata,
                pricing: ShoppingPricing(
                    quantity: ExactDecimal("2"), unitName: "piece", unitPrice: Money("10", currency: .usd),
                    discount: Money("2", currency: .usd), userTaxRate: ExactDecimal("0.1")), checked: true)
            unchecked = try item(
                "Unchecked", metadata: base.metadata,
                pricing: ShoppingPricing(
                    quantity: ExactDecimal("3"), unitName: "piece", unitPrice: Money("5", currency: .usd)),
                checked: false)
            trashed = try item(
                "Trashed",
                metadata: RecordMetadata.fixture(
                    spaceID: space, createdAt: base.metadata.createdAt,
                    state: .trashed(removedAt: Date(timeIntervalSince1970: 1))),
                pricing: ShoppingPricing(
                    quantity: ExactDecimal("1"), unitName: "piece", unitPrice: Money("100", currency: .usd)),
                checked: true)
            priceless = try item(
                "Priceless", metadata: base.metadata,
                pricing: ShoppingPricing(quantity: ExactDecimal("1"), unitName: "piece"), checked: true)
            foreign = try item(
                "Foreign", metadata: base.metadata,
                pricing: ShoppingPricing(
                    quantity: ExactDecimal("1"), unitName: "piece", unitPrice: Money("10", currency: .eur)),
                checked: true)
        }

        func calculate(
            _ items: [ShoppingItem], rates: [ExchangeRateBasis] = []
        ) throws -> FinancialCalculationResult<ShoppingEstimate> {
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day, reportingCurrency: .usd, rates: rates)
            let list = try ShoppingList(
                id: listID, metadata: base.metadata, name: "Synthetic basket",
                items: items.map { .init(spaceID: base.metadata.spaceID, id: $0.id) })
            return try LifeCalculationEngine.shopping(
                ShoppingCalculationRead(context: context, list: list, items: items), currentReadBasis: base.basis)
        }

        func rate() throws -> ExchangeRateBasis {
            try ExchangeRateBasis(
                pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
                provenance: RateProvenance(source: "Synthetic", date: base.day))
        }

        func reference(_ items: ShoppingItem...) -> Set<ScopedReference<ShoppingItem>> {
            Set(items.map { .init(spaceID: base.metadata.spaceID, id: $0.id) })
        }
    }

    @Test func checkedUncheckedTrashedAndPricelessItemsAreSeparated() throws {
        let basket = try Basket()
        let result = try basket.calculate([basket.checked, basket.unchecked, basket.trashed, basket.priceless])
        let estimate = try #require(result.value)
        // Checked: (2 * 10 - 2) * 1.1 = 19.8. Unchecked: 3 * 5 = 15. The trashed item has no effect.
        #expect(estimate.total.value == (try ExactRational(ExactDecimal("34.8"))))
        #expect(estimate.checkedTotal.value == (try ExactRational(ExactDecimal("19.8"))))
        #expect(Set(estimate.estimatedItems) == basket.reference(basket.checked, basket.unchecked))
        #expect(result.gaps == ["shopping item: " + basket.priceless.id.rawValue.uuidString])
        #expect(result.coverage != .complete)
    }

    @Test func foreignItemIsConvertedAtTheAcceptedRate() throws {
        let basket = try Basket()
        let result = try basket.calculate(
            [basket.checked, basket.unchecked, basket.trashed, basket.foreign], rates: [basket.rate()])
        let estimate = try #require(result.value)
        // 10 EUR at 1.1 is 11 USD, and it is checked.
        #expect(estimate.total.value == (try ExactRational(ExactDecimal("45.8"))))
        #expect(estimate.checkedTotal.value == (try ExactRational(ExactDecimal("30.8"))))
        #expect(Set(estimate.estimatedItems) == basket.reference(basket.checked, basket.unchecked, basket.foreign))
        #expect(result.gaps.isEmpty)
        #expect(result.coverage == .complete)
    }

    @Test func foreignItemWithoutARateIsAGapAndKeepsTheOtherTotals() throws {
        let basket = try Basket()
        let result = try basket.calculate([basket.checked, basket.unchecked, basket.trashed, basket.foreign])
        let estimate = try #require(result.value)
        #expect(estimate.total.value == (try ExactRational(ExactDecimal("34.8"))))
        #expect(estimate.checkedTotal.value == (try ExactRational(ExactDecimal("19.8"))))
        #expect(Set(estimate.estimatedItems) == basket.reference(basket.checked, basket.unchecked))
        #expect(result.gaps == ["shopping item: " + basket.foreign.id.rawValue.uuidString])
        #expect(result.coverage != .complete)
    }
}
