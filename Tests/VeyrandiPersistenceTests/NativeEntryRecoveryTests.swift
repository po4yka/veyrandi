import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeEntryRecoveryTests {
    @Test func failedWriteKeepsTheEntryOutOfRecoveryUntilRetentionIsConfirmed() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let readOnly = try SwiftDataLedgerCommandReviewStore(
            storeURL: fixture.reviewURL, spaceID: fixture.base.space, storageAllowsSave: false)
        let commands = NativeBookCommands(repository: fixture.ledger, reviews: readOnly, executor: fixture.executor)
        guard case .notRetained = await commands.retainEntry(fixture.review) else {
            Issue.record("An absent review after a write failure must leave the input editable")
            return
        }
        #expect(try await commands.pendingEntry(in: fixture.source) == nil)
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
        let unavailable = NativeBookCommands(
            repository: fixture.ledger, reviews: InterruptedLookup(store: readOnly), executor: fixture.executor)
        guard case .unknown(let error) = await unavailable.retainEntry(fixture.review) else {
            Issue.record("An unreadable store cannot confirm whether the review exists")
            return
        }
        #expect(error is InterruptedLookup.Failure)
        #expect(try await fixture.reviews.read(spaceID: fixture.base.space).isEmpty)
        let writable = NativeBookCommands(
            repository: fixture.ledger, reviews: fixture.reviews, executor: fixture.executor)
        guard case .retained = await writable.retainEntry(fixture.review) else {
            Issue.record("The original command must remain available for retry")
            return
        }
        #expect(try await writable.pendingEntry(in: fixture.source) == fixture.review)
        guard case .accepted(let read) = await writable.commit(fixture.review, at: fixture.base.instant) else {
            Issue.record("The recovered command must commit")
            return
        }
        #expect(read.ledger.journal.map(\.command.identity.operationID) == [fixture.review.operationID])
        #expect(try await writable.pendingEntry(in: read) == nil)
    }

    @Test func unreadableConfirmationResumesTheOriginalCommand() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let reviews = InterruptedLookup(store: fixture.reviews)
        let commands = NativeBookCommands(repository: fixture.ledger, reviews: reviews, executor: fixture.executor)
        guard case .unknown(let error) = await commands.retainEntry(fixture.review) else {
            Issue.record("The first confirmation must fail")
            return
        }
        #expect(error is InterruptedLookup.Failure)
        let reopened = try #require(try await commands.pendingEntry(in: fixture.source))
        #expect(reopened == fixture.review)
        guard case .retained = await commands.retainEntry(reopened) else {
            Issue.record("Retry must find the original review")
            return
        }
        guard case .accepted(let read) = await commands.commit(reopened, at: fixture.base.instant) else {
            Issue.record("The retained command must commit")
            return
        }
        #expect(read.ledger.journal.count == 1)
        #expect(fixture.review.hasAcceptedReceipt(in: read))
        #expect(try await commands.pendingEntry(in: read) == nil)
    }

    @Test func discardingAnUnretainedCommandBlocksLateExecution() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let commands = NativeBookCommands(
            repository: fixture.ledger, reviews: fixture.reviews, executor: fixture.executor)
        let result = try await commands.settleEntry(fixture.review, at: fixture.base.instant)
        #expect(result.disposition == .discarded)
        #expect(result.read == fixture.source)
        guard case .notRetained(let error) = await commands.retainEntry(fixture.review) else {
            Issue.record("The cancelled command must stay discarded")
            return
        }
        #expect(error as? DomainValidationError == .conflict)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.execute(fixture.review, at: fixture.base.instant)
        }
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
        #expect(try await commands.pendingEntry(in: fixture.source) == nil)
    }
}

private actor InterruptedLookup: NativeLedgerCommandReviewStore {
    enum Failure: Error { case interrupted }
    private var interrupted = false
    let store: SwiftDataLedgerCommandReviewStore
    init(store: SwiftDataLedgerCommandReviewStore) { self.store = store }

    func retain(_ review: NativeReviewedLedgerCommand) async throws { try await store.retain(review) }
    func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand] { try await store.read(spaceID: spaceID) }
    func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand? {
        if !interrupted {
            interrupted = true
            throw Failure.interrupted
        }
        return try await store.lookup(operationID: operationID, spaceID: spaceID)
    }
    func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws {
        try await store.acknowledge(review, accepted: accepted)
    }
}
