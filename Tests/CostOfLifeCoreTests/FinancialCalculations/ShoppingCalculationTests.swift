import CostOfLifeCore
import Testing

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
}
