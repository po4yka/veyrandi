import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

/// A read that the test can hold, and a save that the test can make fail.
private actor HeldRepository: LedgerRepository {
    private var book: LedgerBook
    private let owner = EntityID<LocalIdentity>()
    private let storeID = UUID()
    private var holdsNextRead = false
    private var failsReads = false
    private var commitFailure: (any Error)?
    private var held: CheckedContinuation<Void, Never>?
    private var waiter: CheckedContinuation<Void, Never>?

    init(space: SpaceID) throws { book = try LedgerBook(spaceID: space) }

    func holdNextRead() { holdsNextRead = true }
    func waitUntilReadIsHeld() async {
        if held != nil { return }
        await withCheckedContinuation { waiter = $0 }
    }
    func releaseRead() { held?.resume(); held = nil }
    func failReads(_ value: Bool) { failsReads = value }
    func failCommits(with error: (any Error)?) { commitFailure = error }
    /// A change from another writer, such as sync.
    func apply(_ command: LedgerCommand, at instant: Date) throws {
        book = try book.applying(command, at: instant).book
    }

    func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        if holdsNextRead {
            holdsNextRead = false
            await withCheckedContinuation { continuation in
                held = continuation
                waiter?.resume(); waiter = nil
            }
        }
        if failsReads { throw CocoaError(.fileReadUnknown) }
        return try engineRead()
    }

    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        guard expectedBasis == (try engineRead()).basis else { throw DomainValidationError.conflict }
        if let commitFailure { throw commitFailure }
        let result = try book.applying(command, at: instant)
        book = result.book
        return try .init(application: result, read: engineRead())
    }

    private func engineRead() throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }
}

@MainActor
@Suite("Ledger session while a load or a failed save is in the way")
struct NativeLedgerSessionBusyTests {
    private let space = SpaceID()
    private let device = UUID()
    private let instant = Date(timeIntervalSince1970: 1_000)

    private func account(_ name: String) throws -> LedgerCommand {
        try NativeAccountSetup().command(
            .init(
                name: name, type: .cash, opening: try Money("100", currency: .eur),
                date: try FinancialDate(year: 2026, month: 10, day: 13)),
            spaceID: space, deviceID: device, instant: instant)
    }

    private func session(_ repository: HeldRepository) throws -> NativeLedgerSession {
        let reviews = NativeTestReviewStore()
        return NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init()), reviewStore: reviews,
            planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: device)
    }

    @Test("A save that starts during a refresh waits for it and is then accepted")
    func saveWaitsForALoadInProgress() async throws {
        let repository = try HeldRepository(space: space)
        let session = try session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        let command = try account("Cash")
        await repository.holdNextRead()
        let load = Task { await session.load() }
        await repository.waitUntilReadIsHeld()
        #expect(session.isLoading)
        let save = Task { await session.commit(command, expectedBasis: basis, at: instant) }
        for _ in 0..<5 { await Task.yield() }
        await repository.releaseRead()
        await load.value
        #expect(await save.value)
        #expect(session.failure == nil)
        #expect(session.book?.accounts.count == 1)
    }

    @Test("A cancelled read is not shown as a book that could not be opened")
    func cancelledLoadIsNotAFailedOpen() async throws {
        let repository = try HeldRepository(space: space)
        let session = try session(repository)
        await repository.holdNextRead()
        let load = Task { await session.load() }
        await repository.waitUntilReadIsHeld()
        load.cancel()
        await repository.releaseRead()
        await load.value
        #expect(session.failure == nil)
        await session.load()
        #expect(session.book != nil)
    }

    @Test("The storage-full cause of one save does not name the failure of the next save")
    func storageFullCauseDoesNotOutliveItsSave() async throws {
        let repository = try HeldRepository(space: space)
        let session = try session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        let command = try account("Cash")
        await repository.failCommits(with: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC)))
        #expect(await session.commit(command, expectedBasis: basis, at: instant) == false)
        #expect(session.failure == .save)
        #expect(session.storageFull)
        await repository.failCommits(with: nil)
        try await repository.apply(try account("Other writer"), at: instant)
        #expect(await session.commit(command, expectedBasis: basis, at: instant) == false)
        #expect(session.failure == .conflict)
        #expect(!session.storageFull)
    }

    @Test("A failed ledger read does not say that the saved reviews cannot be opened")
    func failedLedgerReadLeavesReviewStorageAvailable() async throws {
        let repository = try HeldRepository(space: space)
        let session = try session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        await repository.failReads(true)
        #expect(await session.commit(try account("Cash"), expectedBasis: basis, at: instant) == false)
        #expect(session.failure == .save)
        #expect(!session.reviewStorageUnavailable)
    }

    @Test("A save that is refused while another save runs has a failure, so no caller reads it as saved")
    func refusalWhileAnotherSaveRunsIsAFailure() async throws {
        let repository = try HeldRepository(space: space)
        let session = try session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        let first = try account("Cash"), second = try account("Card")
        await repository.holdNextRead()
        let running = Task { await session.commit(first, expectedBasis: basis, at: instant) }
        await repository.waitUntilReadIsHeld()
        #expect(session.isSaving)
        #expect(await session.commit(second, expectedBasis: basis, at: instant) == false)
        #expect(session.failure == .save)
        await repository.releaseRead()
        #expect(await running.value)
        #expect(session.failure == nil)
        #expect(session.book?.accounts.map(\.name) == ["Cash"])
    }

    @Test("A failed command of a form that will not send it again leaves no unfinished change")
    func refusedOneAttemptCommandLeavesNoKeptReview() async throws {
        let repository = try HeldRepository(space: space)
        let session = try session(repository)
        await session.load()
        let basis = try #require(session.financialRead).basis
        let command = try account("Cash")
        await repository.failCommits(with: CocoaError(.fileWriteUnknown))
        #expect(await session.commit(command, expectedBasis: basis, at: instant) == false)
        #expect(session.pendingReviews.map(\.operationID) == [command.identity.operationID])
        #expect(await session.releaseUnsaved(command, expectedBasis: basis) == .discarded)
        #expect(session.pendingReviews.isEmpty)
        #expect(session.failure == .save, "The cause of the failed save stays for the form")
        let other = try account("Card")
        #expect(await session.commitOnce(other, expectedBasis: basis, at: instant) == false)
        #expect(session.pendingReviews.isEmpty)
        #expect(session.failure == .save)
        await repository.failCommits(with: nil)
        #expect(await session.commitOnce(try account("Wallet"), expectedBasis: basis, at: instant))
        #expect(session.book?.accounts.map(\.name) == ["Wallet"])
    }
}
