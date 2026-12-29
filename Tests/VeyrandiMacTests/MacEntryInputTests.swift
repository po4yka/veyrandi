import Foundation
import Testing
import VeyrandiCore

struct MacEntryInputTests {
    @Test func anEmptyOpeningBalanceIsZero() {
        #expect(MacEntryInput(account: "Bank", amount: "").openingText == "0")
        #expect(MacEntryInput(account: "Bank", amount: "  ").openingText == "0")
        #expect(MacEntryInput(account: "Bank", amount: " 12,50 ").openingText == "12,50")
    }

    @Test func transferToRecoveryReleasesOnlyTheSubmittedDraftOnce() {
        var origin = MacEntryInput(account: "Bank", amount: "12.34")
        var other = MacEntryInput(account: "Cash", amount: "8")
        let submitted = origin.id
        let released = origin.release(submittedID: submitted)
        #expect(released)
        #expect(origin.amount.isEmpty && origin.account.isEmpty)
        let otherReleased = other.release(submittedID: submitted)
        #expect(!otherReleased)
        #expect(other.amount == "8" && other.account == "Cash")
        origin.amount = "7"
        let releasedAgain = origin.release(submittedID: submitted)
        #expect(!releasedAgain)
        #expect(origin.amount == "7")
    }

    @Test func failedAccountSetupSurvivesBookChangesUntilReleased() {
        let first = UUID(), second = UUID()
        var inputs = MacWindowDrafts()
        let date = Date()
        inputs[first] = MacEntryInput(
            account: "Wallet", code: "USD", amount: "12,34", type: .cash, date: date, failed: true)
        let original = inputs[first].id
        #expect(inputs[second].amount.isEmpty && inputs[second].account.isEmpty)
        inputs[second] = MacEntryInput(account: "Cash", amount: "25", failed: true)
        let input = inputs[first]
        #expect(input.id == original && input.failed && input.type == .cash)
        #expect(input.amount == "12,34" && input.account == "Wallet" && input.date == date && input.code == "USD")
        let released = inputs[first].release(submittedID: original)
        #expect(released)
        #expect(inputs[second].failed && inputs[second].account == "Cash" && inputs[second].amount == "25")
        #expect(!inputs[first].failed && inputs[first].amount.isEmpty && inputs[first].account.isEmpty)
    }

    @Test func eachWindowKeepsItsOwnAccountForEachBookUntilFinished() {
        let store = UUID(), other = UUID()
        var first = MacWindowDrafts()
        var second = MacWindowDrafts()
        first[store] = MacEntryInput(account: "Wallet", amount: "12.34")
        second[store] = MacEntryInput(account: "Card", amount: "7")
        #expect(first[other].account.isEmpty && first[other].amount.isEmpty)
        first[other].account = "Bank"
        first[other].amount = "500"
        #expect(first[store].amount == "12.34" && first[store].account == "Wallet")
        first.finish(in: store)
        #expect(first[store].amount.isEmpty && first[store].account.isEmpty)
        #expect(first[other].account == "Bank" && first[other].amount == "500")
        #expect(second[store].amount == "7" && second[store].account == "Card")
    }
}
