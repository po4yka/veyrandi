import Foundation
import Testing
import VeyrandiCore

struct MacEntryInputTests {
    @Test func losingTheDraftSourceRequiresAnExplicitReplacement() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date())
        let first = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: .init()), currency: .eur)
        let other = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: .init()), currency: .usd)
        var draft = MacEntryInput(source: first, amount: "12.34", note: "Lunch")
        draft.beginExpense(from: other)
        #expect(draft.availableSource(in: [other, first]) == first)
        #expect(draft.availableSource(in: [other]) == nil)
        #expect(draft.availableSource(in: []) == nil)
        draft.source = other
        #expect(draft.availableSource(in: [other]) == other)
        #expect(draft.amount == "12.34" && draft.note == "Lunch")
        draft.amount = ""
        draft.beginExpense(from: first)
        #expect(draft.source == other && draft.note == "Lunch")
        draft.note = ""
        draft.beginExpense(from: first)
        #expect(draft.source == first && !draft.hasExpenseDraft)
    }
}
