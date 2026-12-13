import Foundation
import Testing
import VeyrandiCore

struct MacEntryInputTests {
    @Test func transferToRecoveryReleasesOnlyTheSubmittedDraftOnce() {
        var origin = MacEntryInput(amount: "12.34", note: "Lunch")
        var other = MacEntryInput(amount: "8", note: "Taxi")
        let submitted = origin.id
        let submittedReleased = origin.release(submittedID: submitted)
        #expect(submittedReleased)
        #expect(origin.amount.isEmpty && origin.note.isEmpty)
        let otherReleased = other.release(submittedID: submitted)
        #expect(!otherReleased)
        #expect(other.amount == "8" && other.note == "Taxi")
        origin.amount = "7"
        let releasedAgain = origin.release(submittedID: submitted)
        #expect(!releasedAgain)
        #expect(origin.amount == "7")
    }

    @Test func failedEntrySurvivesBookChangesInAnotherWindowUntilReleased() throws {
        let first = UUID(), second = UUID()
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date())
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: .init()), currency: .eur)
        var inputs = MacWindowDrafts()
        inputs[first] = MacEntryInput(source: unit, amount: "12,34", note: "Lunch", failed: true)
        let original = inputs[first].id
        #expect(inputs[second].amount.isEmpty && inputs[second].note.isEmpty && inputs[second].source == nil)
        inputs[second] = MacEntryInput(account: "Cash", amount: "25", failed: true)
        let input = inputs[first]
        #expect(input.id == original && input.failed && input.source == unit)
        #expect(input.amount == "12,34" && input.note == "Lunch")
        let released = inputs[first].release(submittedID: original)
        #expect(released)
        #expect(inputs[second].failed && inputs[second].account == "Cash" && inputs[second].amount == "25")
        #expect(!inputs[first].failed && inputs[first].amount.isEmpty && inputs[first].note.isEmpty)
    }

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
        let firstStore = UUID()
        let otherStore = UUID()
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date())
        let source = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: .init()), currency: .eur)
        var first = MacWindowDrafts()
        var second = MacWindowDrafts()
        first[firstStore] = MacEntryInput(source: source, amount: "12.34", note: "Lunch")
        second[firstStore] = MacEntryInput(source: source, amount: "7", note: "Bus")
        #expect(
            !first[otherStore].hasExpenseDraft && first[otherStore].amount.isEmpty && first[otherStore].note.isEmpty)
        first[otherStore].account = "Bank"
        first[otherStore].amount = "500"
        first[firstStore].beginExpense(from: nil)
        #expect(
            first[firstStore].source == source && first[firstStore].amount == "12.34"
                && first[firstStore].note == "Lunch")
        first.finish(in: firstStore)
        #expect(first[firstStore].source == nil && first[firstStore].amount.isEmpty && first[firstStore].note.isEmpty)
        #expect(first[otherStore].account == "Bank" && first[otherStore].amount == "500")
        #expect(second[firstStore].amount == "7" && second[firstStore].note == "Bus")
    }
}
