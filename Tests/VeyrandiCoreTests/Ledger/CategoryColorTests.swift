import Foundation
import Testing
import VeyrandiCore

/// A new category takes its color by the rule of DESIGN.md section 9.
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
        let housing = try Category(metadata: RecordMetadata(spaceID: space), name: "Rent", color: .housing)
        let removed = try Category(
            metadata: RecordMetadata(spaceID: space, state: .trashed(removedAt: Date())), name: "Old", color: .eating)
        let catalog = LedgerCatalog(categories: [housing, removed])
        #expect(catalog.nextCategoryColor == .eating)
    }
}
