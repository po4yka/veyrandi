import Foundation
import Testing
import VeyrandiCore

struct CategoryColorTests {
    @Test func theFirstUnusedColorInTableOrderComesNext() {
        #expect(CategoryColor.next(after: []) == .housing)
        #expect(CategoryColor.next(after: [.housing, .fees]) == .eating)
        #expect(
            CategoryColor.next(after: [
                .eating, .housing, .fees, .groceries, .transport,
                .travel,
            ]) == .subscriptions)
    }

    @Test func whenAllColorsAreUsedTheLeastUsedOneComesNextFirstInTableOrder() {
        let all = CategoryColor.allCases
        #expect(CategoryColor.next(after: all) == .housing)
        #expect(CategoryColor.next(after: all + [.housing, .eating]) == .fees)
        #expect(CategoryColor.next(after: all + all.filter { $0 != .health }) == .health)
    }

    @Test func aRemovedCategoryDoesNotHoldItsColor() throws {
        let space = SpaceID()
        let housing = try Category(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)), name: "Rent",
            color: .housing)
        let instant = Date(timeIntervalSince1970: 0)
        let removed = try Category(
            metadata: RecordMetadata(spaceID: space, createdAt: instant, state: .trashed(removedAt: instant)),
            name: "Old", color: .eating)
        let catalog = LedgerCatalog(categories: [housing, removed])
        #expect(catalog.nextCategoryColor == .eating)
    }
}
