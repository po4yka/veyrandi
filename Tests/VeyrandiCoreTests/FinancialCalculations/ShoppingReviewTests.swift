import Foundation
import Testing
import VeyrandiCore

@Suite struct ShoppingReviewTests {
    private struct Parts {
        let base: FinancialEngineFixture
        let context: FinancialCalculationContext
        let space: SpaceID

        init() throws {
            base = try FinancialEngineFixture()
            space = base.metadata.spaceID
            context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        }

        func removed() throws -> RecordMetadata {
            try RecordMetadata.fixture(
                spaceID: space, createdAt: base.metadata.createdAt, state: .trashed(removedAt: base.metadata.createdAt))
        }

        func item(
            _ id: EntityID<ShoppingItem> = EntityID(), list: EntityID<ShoppingList>, price: String? = "10",
            metadata: RecordMetadata? = nil, checked: Bool = false
        ) throws -> ShoppingItem {
            try ShoppingItem(
                id: id, metadata: metadata ?? base.metadata, list: .init(spaceID: space, id: list),
                definition: ShoppingItemDefinition(
                    name: "Synthetic item",
                    pricing: ShoppingPricing(
                        quantity: ExactDecimal("1"), unitName: "piece",
                        unitPrice: price.map { try Money($0, currency: .usd) }),
                    checked: checked))
        }

        func list(linking ids: [EntityID<ShoppingItem>]) throws -> ShoppingList {
            try ShoppingList(
                metadata: base.metadata, name: "Synthetic basket",
                items: ids.map { .init(spaceID: space, id: $0) })
        }

        func calculate(_ list: ShoppingList, _ items: [ShoppingItem]) throws -> FinancialCalculationResult<
            ShoppingEstimate
        > {
            try LifeCalculationEngine.shopping(
                ShoppingCalculationRead(context: context, list: list, items: items), currentReadBasis: base.basis)
        }
    }

    // F475
    @Test func removedItemThatTheListNoLongerLinksIsIgnored() throws {
        let parts = try Parts()
        let linked = EntityID<ShoppingItem>()
        let list = try parts.list(linking: [linked])
        let kept = try parts.item(linked, list: list.id)
        let removed = try parts.item(list: list.id, metadata: parts.removed())
        let result = try parts.calculate(list, [kept, removed])
        #expect(result.value?.total.value == (try ExactRational(ExactDecimal("10"))))
        #expect(result.value?.estimatedItems.map(\.id) == [linked])
    }

    @Test func effectiveItemThatTheListDoesNotLinkFails() throws {
        let parts = try Parts()
        let linked = EntityID<ShoppingItem>()
        let list = try parts.list(linking: [linked])
        let extra = try parts.item(list: list.id)
        #expect(throws: DomainValidationError.missingReference("shopping list items")) {
            try parts.calculate(list, [parts.item(linked, list: list.id), extra])
        }
    }

    @Test func linkedItemMissingFromTheInputFails() throws {
        let parts = try Parts()
        let list = try parts.list(linking: [EntityID<ShoppingItem>()])
        #expect(throws: DomainValidationError.missingReference("shopping list items")) {
            try parts.calculate(list, [])
        }
    }

    @Test func removedItemOfAnotherSpaceStillFails() throws {
        let parts = try Parts()
        let list = try parts.list(linking: [])
        let foreign = SpaceID()
        let metadata = try RecordMetadata.fixture(
            spaceID: foreign, createdAt: parts.base.metadata.createdAt,
            state: .trashed(removedAt: parts.base.metadata.createdAt))
        let item = try ShoppingItem(
            metadata: metadata, list: .init(spaceID: foreign, id: list.id),
            definition: ShoppingItemDefinition(
                name: "Foreign", pricing: ShoppingPricing(quantity: ExactDecimal("1"), unitName: "piece")))
        #expect(throws: DomainValidationError.scopeMismatch) { try parts.calculate(list, [item]) }
    }

    @Test func moreThanTenThousandItemsFail() throws {
        let parts = try Parts()
        let list = try parts.list(linking: [])
        let removed = try parts.removed()
        let items = try (0...10000).map { _ in try parts.item(list: list.id, metadata: removed) }
        #expect(throws: DomainValidationError.outOfRange("shopping items")) { try parts.calculate(list, items) }
    }

    @Test func estimatedItemsAndGapsFollowTheItemIDNotTheInputOrder() throws {
        let parts = try Parts()
        let ids = (0..<4).map { _ in EntityID<ShoppingItem>() }
        let list = try parts.list(linking: ids)
        let items = try ids.enumerated().map { index, id in
            try parts.item(id, list: list.id, price: index.isMultiple(of: 2) ? "10" : nil)
        }
        let forward = try parts.calculate(list, items)
        let backward = try parts.calculate(list, items.reversed())
        #expect(forward.value?.estimatedItems == backward.value?.estimatedItems)
        #expect(forward.gaps == backward.gaps)
        let ordered = forward.value?.estimatedItems.map(\.id.rawValue.uuidString) ?? []
        #expect(ordered == ordered.sorted())
        #expect(forward.gaps == forward.gaps.sorted())
    }
}
