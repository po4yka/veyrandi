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

    @Test func eachWindowKeepsItsOwnDraftForEachBookUntilFinished() throws {
        let firstSpace = SpaceID()
        let otherSpace = SpaceID()
        let metadata = try RecordMetadata(spaceID: firstSpace, createdAt: Date())
        let source = try AccountUnit(
            metadata: metadata, account: .init(spaceID: firstSpace, id: .init()), currency: .eur)
        var first = MacWindowDrafts()
        var second = MacWindowDrafts()
        first[firstSpace] = MacEntryInput(source: source, amount: "12.34", note: "Lunch")
        second[firstSpace] = MacEntryInput(source: source, amount: "7", note: "Bus")
        #expect(
            !first[otherSpace].hasExpenseDraft && first[otherSpace].amount.isEmpty && first[otherSpace].note.isEmpty)
        first[otherSpace].account = "Bank"
        first[otherSpace].amount = "500"
        first[firstSpace].beginExpense(from: nil)
        #expect(
            first[firstSpace].source == source && first[firstSpace].amount == "12.34"
                && first[firstSpace].note == "Lunch")
        first.finish(in: firstSpace)
        #expect(first[firstSpace].source == nil && first[firstSpace].amount.isEmpty && first[firstSpace].note.isEmpty)
        #expect(first[otherSpace].account == "Bank" && first[otherSpace].amount == "500")
        #expect(second[firstSpace].amount == "7" && second[firstSpace].note == "Bus")
    }
}
