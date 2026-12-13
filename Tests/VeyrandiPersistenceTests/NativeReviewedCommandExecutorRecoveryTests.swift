import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeReviewExecutorRecoveryTests {
    @Test func reopenedEntryKeepsItsIdentityAndRecognizesAnAcceptedSave() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let other = try ExecutorRecoveryStores(fixture: fixture)
        let commands = NativeBookCommands(repository: other.ledger, reviews: other.reviews, executor: other.executor)
        let original = try #require(try await commands.pendingEntry(in: fixture.source))
        #expect(original == fixture.review)
        let source = try refreshedAccess(in: fixture.source)
        #expect(try await commands.pendingEntry(in: source) == original)
        _ = try await other.ledger.commit(original.command, expectedBasis: original.basis, at: fixture.base.instant)
        let current = try await other.ledger.read(spaceID: fixture.base.space)
        #expect(try await commands.pendingEntry(in: refreshedAccess(in: current)) == nil)
        #expect(try await other.reviews.read(spaceID: fixture.base.space).isEmpty)
        #expect(current.ledger.accounts.count == 1)
        #expect(current.ledger.journal.count == fixture.source.ledger.journal.count + 1)
    }

    @Test func concurrentExecuteAndDiscardAcceptExactlyOneOriginalOutcome() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let other = try ExecutorRecoveryStores(fixture: fixture)
        async let execution = executorAttempt {
            try await fixture.executor.execute(fixture.review, at: fixture.base.instant)
        }
        async let cancellation = other.executor.abandon(
            operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
            expectedBasis: fixture.review.basis, at: fixture.base.instant)
        let (executed, abandoned) = try await (execution, cancellation)
        let current = try await other.ledger.read(spaceID: fixture.base.space)
        let receipts = try await other.executor.cancelledCommands(spaceID: fixture.base.space)
        if abandoned.disposition == .discarded {
            #expect(current == fixture.source)
            #expect(receipts.count == 1)
            guard case .failure(let error) = executed else { Issue.record("Cancelled intent executed"); return }
            #expect(error as? DomainValidationError == .conflict)
        } else {
            #expect(current.ledger.accounts.count == 1)
            #expect(current.ledger.journal.count == 1)
            #expect(receipts.isEmpty)
            #expect(try executed.get().read == current)
        }
        #expect(abandoned.read == current)
        #expect(try await other.reviews.read(spaceID: fixture.base.space).isEmpty)
    }

    @Test func cancellationSaveFailureKeepsExactReviewAndBlocksNoUnacceptedMoney() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let failed = try ExecutorRecoveryStores(
            fixture: fixture,
            cancellationObserver: { stage in
                if stage == .beforeSave { throw ExecutorRecoveryFault.beforeSave }
            })
        await #expect(throws: ExecutorRecoveryFault.beforeSave) {
            try await failed.executor.abandon(
                operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
                expectedBasis: fixture.review.basis, at: fixture.base.instant)
        }
        #expect(try await failed.ledger.read(spaceID: fixture.base.space) == fixture.source)
        #expect(
            try await failed.reviews.lookup(operationID: fixture.review.operationID, spaceID: fixture.base.space)
                == fixture.review)
        #expect(try await failed.executor.cancelledCommands(spaceID: fixture.base.space).isEmpty)
        let accepted = try await fixture.executor.execute(fixture.review, at: fixture.base.instant)
        #expect(accepted.read.ledger.journal.count == 1)
    }

    @Test func cancellationLostAcknowledgementPersistsOriginalTombstoneAndCleansOnlyMatchingReview() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let unknown = try ExecutorRecoveryStores(
            fixture: fixture,
            cancellationObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw ExecutorRecoveryFault.unknown }
            })
        await #expect(throws: ExecutorRecoveryFault.unknown) {
            try await unknown.executor.abandon(
                operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
                expectedBasis: fixture.review.basis, at: fixture.base.instant)
        }
        let reopened = try ExecutorRecoveryStores(fixture: fixture)
        let receipts = try await reopened.executor.cancelledCommands(spaceID: fixture.base.space)
        #expect(receipts.count == 1)
        #expect(receipts.first?.operationID == fixture.review.operationID)
        #expect(receipts.first?.basis == fixture.review.basis)
        #expect(try await reopened.ledger.read(spaceID: fixture.base.space) == fixture.source)
        await #expect(throws: DomainValidationError.conflict) { try await reopened.reviews.retain(fixture.review) }
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.executor.execute(fixture.review, at: fixture.base.instant)
        }
        let resolved = try await reopened.executor.abandon(
            operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
            expectedBasis: fixture.review.basis, at: fixture.base.instant)
        #expect(resolved.disposition == .discarded)
        #expect(try await reopened.reviews.read(spaceID: fixture.base.space).isEmpty)
        #expect(try await reopened.executor.cancelledCommands(spaceID: fixture.base.space) == receipts)
    }

    @Test func reviewRemovalFailureCannotReviveDurablyCancelledExecution() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let readonly = try ExecutorRecoveryStores(fixture: fixture, reviewsAllowSave: false)
        await #expect(throws: (any Error).self) {
            try await readonly.executor.abandon(
                operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
                expectedBasis: fixture.review.basis, at: fixture.base.instant)
        }
        #expect(try await readonly.executor.cancelledCommands(spaceID: fixture.base.space).count == 1)
        #expect(try await readonly.ledger.read(spaceID: fixture.base.space) == fixture.source)
        #expect(
            try await readonly.reviews.lookup(operationID: fixture.review.operationID, spaceID: fixture.base.space)
                == fixture.review)
        await #expect(throws: DomainValidationError.conflict) {
            try await readonly.executor.execute(fixture.review, at: fixture.base.instant)
        }
        let reopened = try ExecutorRecoveryStores(fixture: fixture)
        #expect(
            try await reopened.executor.abandon(
                operationID: fixture.review.operationID, payloadDigest: fixture.review.command.identity.payloadDigest,
                expectedBasis: fixture.review.basis, at: fixture.base.instant
            ).disposition == .discarded)
        #expect(try await reopened.reviews.read(spaceID: fixture.base.space).isEmpty)
    }

    @Test func savedLedgerLostAcknowledgementAndReadonlyQueueResolveOriginalFinancialReceipt() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        try await fixture.reviews.retain(fixture.review)
        let unknown = try ExecutorRecoveryStores(
            fixture: fixture,
            ledgerObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw ExecutorRecoveryFault.unknown }
            })
        await #expect(throws: ExecutorRecoveryFault.unknown) {
            try await unknown.executor.execute(fixture.review, at: fixture.base.instant)
        }
        let readonly = try ExecutorRecoveryStores(fixture: fixture, reviewsAllowSave: false)
        await #expect(throws: (any Error).self) {
            try await readonly.executor.execute(fixture.review, at: fixture.base.instant)
        }
        #expect(try await readonly.ledger.read(spaceID: fixture.base.space).ledger.journal.count == 1)
        let reopened = try ExecutorRecoveryStores(fixture: fixture)
        let accepted = try await reopened.executor.execute(fixture.review, at: fixture.base.instant)
        #expect(accepted.application.replayed)
        #expect(accepted.read.ledger.journal.count == 1)
        #expect(try await reopened.reviews.read(spaceID: fixture.base.space).isEmpty)
        #expect(try await reopened.executor.cancelledCommands(spaceID: fixture.base.space).isEmpty)
    }
}

private struct ExecutorRecoveryStores {
    let ledger: SwiftDataLedgerRepository
    let reviews: SwiftDataLedgerCommandReviewStore
    let executor: SwiftDataReviewedCommandExecutor
    init(
        fixture: ReviewedExecutorFixture, reviewsAllowSave: Bool = true,
        cancellationObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil,
        ledgerObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) throws {
        ledger = try .init(
            storeURL: fixture.ledgerURL, spaceID: fixture.base.space, localOwner: fixture.base.owner,
            commitObserver: ledgerObserver, clock: Date.init)
        reviews = try .init(
            storeURL: fixture.reviewURL, spaceID: fixture.base.space, storageAllowsSave: reviewsAllowSave)
        executor = .init(ledger: ledger, reviews: reviews, cancellationObserver: cancellationObserver)
    }
}
private enum ExecutorRecoveryFault: Error { case beforeSave, unknown }
private func executorAttempt<Value: Sendable>(
    _ operation: @Sendable () async throws -> Value
) async -> Result<Value, any Error> {
    do { return .success(try await operation()) } catch { return .failure(error) }
}

extension NativeReviewExecutorRecoveryTests {
    @Test("A lost review with no receipt is cancelled, and its command can never run after that")
    func abandonWithoutARetainedReviewRecordsACancellation() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let review = fixture.review, space = fixture.base.space
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.abandon(
                operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
                expectedBasis: review.basis, at: fixture.base.instant)
        }
        #expect(try await fixture.executor.cancelledCommands(spaceID: space).isEmpty)
        let outcome = try await fixture.executor.cancelLostReview(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.basis, at: fixture.base.instant)
        let foreign = try CalculationReadBasis(
            spaceID: space, principal: review.basis.principal, storeID: UUID(),
            storeGeneration: review.basis.storeGeneration, accessRevision: review.basis.accessRevision)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.cancelLostReview(
                operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
                expectedBasis: foreign, at: fixture.base.instant)
        }
        #expect(outcome.disposition == .discarded && outcome.read == fixture.source)
        #expect(try await fixture.executor.cancelledCommands(spaceID: space).map(\.operationID) == [review.operationID])
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.execute(review, at: fixture.base.instant)
        }
    }

    @Test("A lost review whose command has a receipt stays saved and gets no cancellation")
    func abandonWithoutARetainedReviewKeepsAnAcceptedReceipt() async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let review = fixture.review, space = fixture.base.space
        try await fixture.reviews.retain(review)
        _ = try await fixture.executor.execute(review, at: fixture.base.instant)
        let outcome = try await fixture.executor.cancelLostReview(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.basis, at: fixture.base.instant)
        #expect(outcome.disposition == .saved)
        #expect(try await fixture.executor.cancelledCommands(spaceID: space).isEmpty)
    }

    @Test("A receipt that sync brings after a cancellation is reported as saved")
    func aReceiptThatSyncBringsAfterACancellationIsSaved() async throws {
        let fixture = try await ReviewedExecutorFixture()
        let otherFolder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: otherFolder, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: fixture.folder)
            try? FileManager.default.removeItem(at: otherFolder)
        }
        let review = fixture.review, base = fixture.base, space = base.space
        let digest = review.command.identity.payloadDigest
        let cancelled = try await fixture.executor.cancelLostReview(
            operationID: review.operationID, payloadDigest: digest, expectedBasis: review.basis, at: base.instant)
        #expect(cancelled.disposition == .discarded)
        let other = try SwiftDataLedgerRepository(
            storeURL: otherFolder.appending(path: "ledger.sqlite"), spaceID: space, localOwner: base.owner,
            clock: Date.init)
        _ = try await other.commit(
            review.command, expectedBasis: other.read(spaceID: space).basis, at: base.instant)
        let ledger = try SwiftDataLedgerRepository(
            storeURL: fixture.ledgerURL, spaceID: space, localOwner: base.owner, clock: Date.init)
        _ = try await ledger.merge(other.syncCommands(spaceID: space).map(\.command), held: [], spaceID: space)
        let current = try await ledger.read(spaceID: space)
        #expect(current.ledger.journal.map(\.command.identity.operationID) == [review.operationID])
        let outcome = try await fixture.executor.cancelLostReview(
            operationID: review.operationID, payloadDigest: digest, expectedBasis: review.basis, at: base.instant)
        #expect(outcome.disposition == .saved && outcome.read == current)
    }
}

private func refreshedAccess(in read: FinancialEngineRead) throws -> FinancialEngineRead {
    let basis = read.basis
    return try FinancialEngineRead(
        ledger: read.ledger,
        basis: .init(
            spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: basis.storeGeneration,
            accessRevision: .init(
                spaceID: basis.spaceID, generation: .init(basis.accessRevision.generation.rawValue + 1))))
}
