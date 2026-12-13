import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeReviewedCommandExecutorTests {
    @Test func retainedOriginalExecutesOnceAndDiscardReadsItsActualSavedReceipt() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let accepted = try await fixture.executor.execute(fixture.review, at: fixture.base.instant)
        #expect(accepted.read.ledger.accounts.count == 1)
        #expect(accepted.read.ledger.journal.count == 1)
        let replay = try await fixture.executor.execute(fixture.review, at: fixture.base.instant)
        #expect(replay.application.replayed)
        #expect(replay.read == accepted.read)
        let outcome = try await fixture.executor.abandon(
            operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
            expectedBasis: fixture.review.basis, at: fixture.base.instant)
        #expect(outcome.disposition == .saved)
        #expect(outcome.read == accepted.read)
        #expect(try await fixture.reviews.read(spaceID: fixture.base.space).isEmpty)
    }

    @Test func discardedOriginalCannotBeReRetainedOrExecutedAfterAnotherWindowResumes() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let discarded = try await fixture.executor.abandon(
            operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
            expectedBasis: fixture.review.basis, at: fixture.base.instant)
        #expect(discarded.disposition == .discarded)
        #expect(discarded.read == fixture.source)
        await #expect(throws: (any Error).self) { try await fixture.reviews.retain(fixture.review) }
        let otherLedger = try SwiftDataLedgerRepository(
            storeURL: fixture.ledgerURL, spaceID: fixture.base.space, localOwner: fixture.base.owner, clock: Date.init)
        let otherReviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: fixture.reviewURL, spaceID: fixture.base.space)
        let otherExecutor = SwiftDataReviewedCommandExecutor(ledger: otherLedger, reviews: otherReviews)
        await #expect(throws: (any Error).self) {
            try await otherExecutor.execute(fixture.review, at: fixture.base.instant)
        }
        #expect(try await otherLedger.read(spaceID: fixture.base.space) == fixture.source)
        #expect(try await otherReviews.read(spaceID: fixture.base.space).isEmpty)
    }
}

struct ReviewedExecutorFixture {
    let base: NativeLedgerFixture
    let folder: URL
    let ledgerURL: URL
    let ledger: SwiftDataLedgerRepository
    let reviewURL: URL
    let reviews: SwiftDataLedgerCommandReviewStore
    let executor: SwiftDataReviewedCommandExecutor
    let source: FinancialEngineRead
    let review: NativeReviewedLedgerCommand
    init() async throws {
        base = try NativeLedgerFixture()
        folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        ledgerURL = folder.appending(path: "ledger.sqlite"); reviewURL = folder.appending(path: "reviews.sqlite")
        ledger = try SwiftDataLedgerRepository(
            storeURL: ledgerURL, spaceID: base.space, localOwner: base.owner, clock: Date.init)
        reviews = try .init(storeURL: reviewURL, spaceID: base.space)
        executor = .init(ledger: ledger, reviews: reviews)
        source = try await ledger.read(spaceID: base.space)
        review = try .init(
            command: base.command(
                "native execute", [.account(base.source), .unit(base.sourceUnit), .opening(base.sourceOpening)]),
            source: source, preparedAt: base.instant)
    }
}
