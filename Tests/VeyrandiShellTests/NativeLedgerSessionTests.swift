import Foundation
import Observation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor
@Suite("Native durable acceptance presentation")
struct NativeLedgerSessionTests {
    @Test("Only a changed read basis republishes the ledger projection")
    func projectionTracksTheFullReadBasis() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .beforeSave)
        let session = fixture.session(repository)
        await session.load()
        let published = Mutex(false)
        let initial = withObservationTracking {
            session.financialRead?.basis
        } onChange: {
            published.withLock { $0 = true }
        }
        let basis = try #require(initial)
        await session.load()
        let accepted = await session.commit(fixture.command, expectedBasis: basis, at: fixture.instant)
        #expect(!accepted)
        #expect(session.failure == .save)
        let refreshed = published.withLock { $0 }
        #expect(!refreshed)
        try await repository.changeAccess()
        await session.load()
        let changed = published.withLock { $0 }
        #expect(changed)
        let next = try #require(session.financialRead?.basis)
        #expect(next.storeGeneration == basis.storeGeneration)
        #expect(next.accessRevision != basis.accessRevision)
    }

    @Test("Failed save keeps the accepted snapshot")
    func failedSave() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .beforeSave)
        let session = fixture.session(repository)
        await session.load()
        let initial = session.book
        #expect(
            await session.commit(
                fixture.command, expectedBasis: try #require(session.financialRead).basis, at: fixture.instant) == false
        )
        #expect(session.book == initial)
        #expect(session.failure == .save)
    }

    @Test("Lost acknowledgement resolves the exact original receipt")
    func lostAcknowledgement() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSave)
        let session = fixture.session(repository)
        await session.load()
        #expect(
            await session.commit(
                fixture.command, expectedBasis: try #require(session.financialRead).basis, at: fixture.instant))
        #expect(session.book?.accounts.count == 1)
        #expect(session.book?.journal.count == 1)
        #expect(session.failure == nil)
        #expect(
            await session.commit(
                fixture.command, expectedBasis: try #require(session.financialRead).basis, at: fixture.instant))
        #expect(session.book?.journal.count == 1)
    }

    @Test("Unavailable original lookup stays unknown, including another failed read")
    func unknownOutcome() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSaveLookupFailure)
        let session = fixture.session(repository)
        await session.load()
        let prior = session.book
        #expect(
            await session.commit(
                fixture.command, expectedBasis: try #require(session.financialRead).basis, at: fixture.instant) == false
        )
        #expect(session.failure == .unknownOutcome)
        #expect(session.book == prior)
        await session.load()
        #expect(session.failure == .unknownOutcome)
    }
}

private struct SessionFixture {
    let space = SpaceID()
    let device = UUID()
    let instant = Date(timeIntervalSince1970: 1_000)
    let command: LedgerCommand

    init() throws {
        let terms = NativeAccountTerms(
            name: "Synthetic", type: .cash, opening: try Money("1000", currency: .eur),
            date: try FinancialDate(year: 2026, month: 10, day: 13))
        command = try NativeAccountSetup().command(terms, spaceID: space, deviceID: device, instant: instant)
    }

    @MainActor
    func session(_ repository: SessionRepository, reviews: NativeTestReviewStore = .init()) -> NativeLedgerSession {
        NativeLedgerSession(
            repository: repository, draftStore: SessionDrafts(), entryDefaultsStore: SessionDefaults(),
            reviewStore: reviews,
            planningDraftStore: NativeTestPlanningDraftStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: device, now: Date.init)
    }
}

private enum SessionFailure: Error { case unavailable }

private actor SessionDefaults: NativeEntryDefaultsStore {
    func read() async throws -> NativeEntryDefaults { try .init() }
    func save(_ value: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults {
        throw SessionFailure.unavailable
    }
}

private actor SessionRepository: LedgerRepository {
    enum Mode: Hashable, Sendable { case beforeSave, afterSave, afterSaveLookupFailure }
    private var book: LedgerBook
    private var storeID = UUID()
    private var accessGeneration = Revision.initial
    private let ownerID = EntityID<LocalIdentity>()
    private var mode: Mode
    private var wrote = false
    private var attempts = 0
    func attemptCount() -> Int { attempts }

    init(space: SpaceID, mode: Mode) throws {
        book = try LedgerBook(spaceID: space)
        self.mode = mode
    }

    func makeReadable() { mode = .afterSave }
    func replaceStoreIdentity() { storeID = UUID() }
    func changeAccess() throws { accessGeneration = try accessGeneration.advanced() }

    func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        if wrote, mode == .afterSaveLookupFailure { throw SessionFailure.unavailable }
        return try engineRead(book)
    }

    private func engineRead(_ book: LedgerBook) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: ownerID, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: accessGeneration)))
    }

    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        attempts += 1
        let actual = try engineRead(book).basis
        guard expectedBasis.spaceID == actual.spaceID, expectedBasis.storeID == actual.storeID,
            expectedBasis.principal == actual.principal, expectedBasis.accessRevision == actual.accessRevision
        else { throw DomainValidationError.conflict }
        if mode == .beforeSave { throw SessionFailure.unavailable }
        let result = try book.applying(command, at: instant)
        book = result.book
        wrote = true
        if result.replayed { return try .init(application: result, read: engineRead(result.book)) }
        throw SessionFailure.unavailable
    }
}

private actor SessionDrafts: NativeEntryDraftStore {
    func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] { [] }
    func save(_ draft: NativeEntryDraft) async throws { throw SessionFailure.unavailable }
    func remove(id: UUID, spaceID: SpaceID) async throws { throw SessionFailure.unavailable }
}

extension NativeLedgerSessionTests {
    @Test func retainingReviewAndExactDiscardNeverDispatchFinancialMoney() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .beforeSave)
        let reviews = NativeTestReviewStore()
        let first = fixture.session(repository, reviews: reviews)
        await first.load()
        let source = try #require(first.financialRead)
        let retained = try #require(
            await first.retainReviewedCommand(
                fixture.command, expectedBasis: source.basis, at: fixture.instant))
        #expect(first.pendingReviews == [retained])
        #expect(first.financialRead == source)
        #expect(await repository.attemptCount() == 0)
        let second = fixture.session(repository, reviews: reviews)
        await second.load()
        #expect(second.pendingReviews == [retained])
        let changed = await second.abandonReviewedCommand(
            operationID: retained.operationID, payloadDigest: retained.command.identity.payloadDigest + " changed",
            expectedBasis: source.basis)
        #expect(changed == .blocked)
        #expect(second.pendingReviews == [retained])
        let discarded = await second.abandonReviewedCommand(
            operationID: retained.operationID, payloadDigest: retained.command.identity.payloadDigest,
            expectedBasis: source.basis)
        #expect(discarded == .discarded)
        #expect(second.pendingReviews.isEmpty)
        #expect(try await reviews.read(spaceID: fixture.space).isEmpty)
        #expect(second.financialRead == source)
        #expect(await repository.attemptCount() == 0)
    }

    @Test func discardingUnknownOutcomeChecksOriginalReceiptAndDoesNotRecallSavedMoney() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSaveLookupFailure)
        let session = fixture.session(repository)
        await session.load()
        let source = try #require(session.financialRead)
        #expect(await session.commit(fixture.command, expectedBasis: source.basis, at: fixture.instant) == false)
        #expect(session.failure == .unknownOutcome)
        let blocked = await session.abandonReviewedCommand(
            operationID: fixture.command.identity.operationID, payloadDigest: fixture.command.identity.payloadDigest,
            expectedBasis: source.basis)
        #expect(blocked == .blocked)
        #expect(session.failure == .unknownOutcome)
        #expect(session.pendingReviews.count == 1)
        await repository.makeReadable()
        let saved = await session.abandonReviewedCommand(
            operationID: fixture.command.identity.operationID, payloadDigest: fixture.command.identity.payloadDigest,
            expectedBasis: source.basis)
        #expect(saved == .saved)
        #expect(session.pendingReviews.isEmpty)
        #expect(session.book?.accounts.count == 1)
        #expect(session.book?.journal.count == 1)
        #expect(await repository.attemptCount() == 1)
    }

    @Test func unknownReviewSurvivesSessionReplacementAndResolvesWithoutDispatch() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSaveLookupFailure)
        let reviews = NativeTestReviewStore()
        let first = fixture.session(repository, reviews: reviews)
        await first.load()
        #expect(
            await first.commit(
                fixture.command, expectedBasis: try #require(first.financialRead).basis, at: fixture.instant) == false)
        #expect(try await reviews.read(spaceID: fixture.space).count == 1)
        await repository.makeReadable()
        let replacement = fixture.session(repository, reviews: reviews)
        await replacement.load()
        #expect(replacement.book?.journal.count == 1)
        #expect(await repository.attemptCount() == 1)
        #expect(replacement.pendingReviews.isEmpty)
        #expect(try await reviews.read(spaceID: fixture.space).isEmpty)
    }

    @Test func failedReviewRetentionPreventsFinancialAcceptance() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSave)
        let reviews = NativeTestReviewStore()
        await reviews.failRetention()
        let session = fixture.session(repository, reviews: reviews)
        await session.load()
        #expect(
            await session.commit(
                fixture.command, expectedBasis: try #require(session.financialRead).basis, at: fixture.instant) == false
        )
        #expect(session.book?.journal.isEmpty == true)
        #expect(try await repository.read(spaceID: fixture.space).ledger.journal.isEmpty)
        #expect(await repository.attemptCount() == 0)
    }
}

extension NativeLedgerSessionTests {
    @Test func unresolvedReviewNeedsExplicitCurrentScopeAndNeverDispatchesDuringLoad() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .beforeSave)
        let reviews = NativeTestReviewStore()
        let first = fixture.session(repository, reviews: reviews)
        await first.load()
        #expect(
            await first.commit(
                fixture.command, expectedBasis: try #require(first.financialRead).basis, at: fixture.instant) == false)
        let replacement = fixture.session(repository, reviews: reviews)
        await replacement.load()
        #expect(replacement.pendingReviews.count == 1)
        #expect(await repository.attemptCount() == 1)
        await repository.replaceStoreIdentity()
        let other = fixture.session(repository, reviews: reviews)
        await other.load()
        #expect(other.pendingReviews.isEmpty)
        #expect(
            await other.commit(
                fixture.command, expectedBasis: try #require(other.financialRead).basis, at: fixture.instant) == false)
        #expect(other.failure == .conflict)
        #expect(await repository.attemptCount() == 1)
        #expect(try await reviews.read(spaceID: fixture.space).count == 1)
        let kept = try #require(other.foreignReviews.first)
        #expect(other.foreignReviews.count == 1)
        let outcome = await other.abandonReviewedCommand(
            operationID: kept.operationID, payloadDigest: kept.command.identity.payloadDigest,
            expectedBasis: kept.basis)
        #expect(outcome == .discarded)
        #expect(other.foreignReviews.isEmpty)
        #expect(try await reviews.read(spaceID: fixture.space).isEmpty)
        #expect(await repository.attemptCount() == 1)
    }
}

extension NativeLedgerSessionTests {
    @Test func hotSessionRebindingCannotDispatchOrClaimCachedReceipt() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSave)
        let session = fixture.session(repository)
        await session.load()
        await repository.replaceStoreIdentity()
        #expect(
            await session.commit(
                fixture.command, expectedBasis: try #require(session.financialRead).basis, at: fixture.instant) == false
        )
        #expect(await repository.attemptCount() == 0)
        let other = try SessionRepository(space: fixture.space, mode: .afterSave)
        let accepted = fixture.session(other)
        await accepted.load()
        #expect(
            await accepted.commit(
                fixture.command, expectedBasis: try #require(accepted.financialRead).basis, at: fixture.instant))
        await other.replaceStoreIdentity()
        #expect(
            await accepted.commit(
                fixture.command, expectedBasis: try #require(accepted.financialRead).basis, at: fixture.instant)
                == false)
        #expect(accepted.failure == .conflict)
    }
}

extension NativeLedgerSessionTests {
    @Test func changedAccessCannotConfirmDiscardOfAnAbsentOriginalReview() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .beforeSave)
        let session = fixture.session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        try await repository.changeAccess()
        let outcome = await session.abandonReviewedCommand(
            operationID: fixture.command.identity.operationID, payloadDigest: fixture.command.identity.payloadDigest,
            expectedBasis: basis)
        #expect(outcome == .blocked)
        #expect(session.failure == .conflict)
        #expect(await repository.attemptCount() == 0)
    }

    @Test func changedAccessCannotConfirmAnAcceptedOriginalReview() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSave)
        let session = fixture.session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        #expect(await session.commit(fixture.command, expectedBasis: basis, at: fixture.instant))
        try await repository.changeAccess()
        let outcome = await session.abandonReviewedCommand(
            operationID: fixture.command.identity.operationID, payloadDigest: fixture.command.identity.payloadDigest,
            expectedBasis: basis)
        #expect(outcome == .blocked)
        #expect(session.failure == .conflict)
        #expect(session.book?.journal.count == 1)
        #expect(await repository.attemptCount() == 1)
    }
}
