import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeEntrySessionTests {
    @Test(.timeLimit(.minutes(1))) func aNormalSaveDoesNotReportAnUnresolvedOutcome() async throws {
        let (entry, repository, _) = try await harness()
        let amounts = NativeEntryAmounts(amount: try Money("12.50", currency: .eur))
        await repository.holdNextCommit()
        let save = Task { await entry.save(amounts: amounts) }
        await repository.waitUntilCommitIsHeld()
        #expect(entry.busy && entry.draft?.prepared != nil)
        #expect(!entry.outcomeUnresolved)
        await repository.releaseCommit()
        await save.value
        #expect(entry.saved && !entry.outcomeUnresolved)
        let draft = try #require(entry.draft)
        let book = try #require(entry.book)
        #expect(book.events.contains { $0.id == draft.eventID })
        #expect(NativeEntryDuplicate.match(draft, book: book, arithmetic: false) == nil)
    }

    @Test(.timeLimit(.minutes(1))) func anEditInProgressDoesNotConflictWithItsOwnResult() async throws {
        let (entry, _, drafts) = try await harness()
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let event = try #require(entry.book?.events.first)
        await entry.beginEdit(event, locale: .init(identifier: "en_US"))
        let edited = try #require(entry.draft)
        let reader = NativeEntrySession(ledger: entry.ledger)
        await entry.save(amounts: .init(amount: try Money("20", currency: .eur)))
        #expect(entry.saved && entry.editConflict == nil)
        let finished = try #require(entry.draft)
        #expect(finished.id == edited.id)
        try await drafts.save(finished)
        await reader.loadDrafts()
        #expect(reader.draftReadState == .ready && reader.retained.isEmpty)
        var linked = finished
        linked.overviewTripID = UUID()
        try await drafts.save(linked)
        await reader.loadDrafts()
        #expect(reader.retained.map(\.id) == [edited.id])
    }

    @Test func unknownOutcomeLocksChangedPayloadUntilReceiptLookup() async throws {
        let (entry, repository, drafts) = try await harness()
        await repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prepared = try #require(entry.draft?.prepared)
        #expect(entry.failure == .unresolved && entry.outcomeUnresolved)
        let reader = NativeEntrySession(ledger: entry.ledger)
        await reader.loadDrafts()
        #expect(reader.retained.map(\.id) == [entry.draft?.id])
        await entry.change { $0.amountText = "99" }
        #expect(entry.draft?.amountText == "12.50")
        #expect(await entry.discard() == false)
        let retained = try #require(await drafts.read(spaceID: entry.ledger.spaceID).first)
        #expect(retained.prepared == prepared)
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.reviewAgain()
        #expect(entry.saved)
        #expect(await repository.commands.count == 1)
    }
}
