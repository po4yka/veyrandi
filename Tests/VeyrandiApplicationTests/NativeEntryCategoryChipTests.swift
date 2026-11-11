import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryCategoryChipTests {
    @Test func chipsAreTheMostUsedActiveCategoriesOfTheKindThenTheRestByName() throws {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let names = ["Rent", "Food", "Bus", "Cafe", "Gym", "Pets", "Zoo", "Books"]
        let categories = try names.map { try VeyrandiCore.Category(metadata: metadata, name: $0, color: .housing) }
        let salary = try VeyrandiCore.Category(
            metadata: metadata, name: "Salary", applicability: .income, color: .housing)
        func expense(_ category: VeyrandiCore.Category) throws -> LedgerEvent {
            let component = try EventComponent(
                metadata: metadata, purpose: .expense, amount: Money("1", currency: .eur))
            let move = try AccountMovement(
                metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
                unit: fixture.sourceUnit, amount: Money("-1", currency: .eur))
            let split = try ClassificationSplit(
                metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
                amount: Money("1", currency: .eur), category: .init(spaceID: fixture.space, id: category.id))
            return try LedgerEvent(
                metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
                content: .init(components: [component], movements: [move], classifications: [split]))
        }
        // Food 3, Cafe 2, Zoo 1.
        let events = try [categories[1], categories[1], categories[1], categories[3], categories[3], categories[6]]
            .map(expense)
        let book = try LedgerBook(spaceID: fixture.space).applying(
            fixture.command(
                "setup",
                [.account(fixture.source), .unit(fixture.sourceUnit)] + (categories + [salary]).map { .category($0) }
                    + events.map { .event($0) }),
            at: fixture.instant
        ).book
        let chips = NativeEntryCategoryChips.chips(for: .expense, in: book).map(\.name)
        #expect(chips == ["Food", "Cafe", "Zoo", "Books", "Bus", "Gym"])
        #expect(NativeEntryCategoryChips.chips(for: .income, in: book).map(\.name) == ["Salary"])
    }
}
