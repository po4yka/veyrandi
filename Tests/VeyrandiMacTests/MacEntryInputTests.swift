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

    @Test func losingTheDraftSourceRequiresAnExplicitReplacement() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date())
        let first = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: .init()), currency: .eur)
        let other = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: .init()), currency: .usd)
        var draft = MacEntryInput(source: first, amount: "12.34", note: "Lunch")
        #expect(draft.availableSource(in: [other, first]) == first)
        #expect(draft.availableSource(in: [other]) == nil)
        #expect(draft.availableSource(in: []) == nil)
        draft.source = other
        #expect(draft.availableSource(in: [other]) == other)
        #expect(draft.amount == "12.34" && draft.note == "Lunch")
    }
}
