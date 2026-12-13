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
        var inputs: [UUID: MacEntryInput] = [:]
        var input = MacEntryInput(source: unit, amount: "12,34", note: "Lunch", failed: true)
        let original = input.id
        input.switchBook(from: first, to: second, failedInputs: &inputs)
        #expect(input.amount.isEmpty && input.note.isEmpty && input.source == nil)
        input = MacEntryInput(account: "Cash", amount: "25", failed: true)
        input.switchBook(from: second, to: first, failedInputs: &inputs)
        #expect(input.id == original && input.failed && input.source == unit)
        #expect(input.amount == "12,34" && input.note == "Lunch")
        let released = input.release(submittedID: original)
        #expect(released)
        input.switchBook(from: first, to: second, failedInputs: &inputs)
        #expect(input.account == "Cash" && input.amount == "25")
        input.switchBook(from: second, to: first, failedInputs: &inputs)
        #expect(!input.failed && input.amount.isEmpty && input.note.isEmpty)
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
