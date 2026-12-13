import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeEntryRecoveryTests {
    @Test func unreadableConfirmationResumesTheOriginalCommand() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let reviews = InterruptedLookup(store: fixture.reviews)
        let commands = NativeBookCommands(repository: fixture.ledger, reviews: reviews, executor: fixture.executor)
        await #expect(throws: InterruptedLookup.Failure.self) {
            try await commands.retainEntry(fixture.review)
        }
        let reopened = try #require(try await commands.pendingEntry(in: fixture.source))
        #expect(reopened == fixture.review)
        try await commands.retainEntry(reopened)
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
        await #expect(throws: DomainValidationError.conflict) {
            try await commands.retainEntry(fixture.review)
        }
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
