import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryCategoryTests {
    @Test func explicitCurrentCategoryClassifiesExpenseAndRemainsAvailableForCorrection() throws {
        let fixture = try NativeEntryFixture()
        let category = try VeyrandiCore.Category(metadata: fixture.source.metadata, name: "Groceries")
        let cash = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try cash.applying(fixture.command("category", [.category(category)]), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.category = .init(spaceID: fixture.space, id: category.id)
        draft.amountText = "30"
        let amount = try Money("30", currency: .eur)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: amount), read: fixture.read(book), deviceID: fixture.device,
            instant: fixture.instant)
        guard case .event(let event) = prepared.command.operations[0] else {
            Issue.record("Expected reviewed expense"); return
        }
        let split = try #require(event.content.classifications.first)
        #expect(split.category == draft.category)
        #expect(split.component.id == draft.componentID)
        #expect(split.amount == amount)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let editing = try NativeEntryDraft.editing(event, book: accepted)
        #expect(editing.category == draft.category)
        let corrected = try NativeEntryPreparation.prepare(
            editing, amounts: .init(amount: Money("40", currency: .eur)),
            read: fixture.read(accepted), deviceID: fixture.device, instant: fixture.instant)
        guard case .event(let changed) = corrected.command.operations[0] else {
            Issue.record("Expected corrected expense"); return
        }
        #expect(changed.content.classifications.first?.id == split.id)
        #expect(changed.content.classifications.first?.category == split.category)
    }
}
