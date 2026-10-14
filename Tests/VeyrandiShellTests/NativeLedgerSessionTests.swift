import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
@Suite("Native durable acceptance presentation")
struct NativeLedgerSessionTests {
    @Test("Failed save keeps the accepted snapshot")
    func failedSave() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .beforeSave)
        let session = fixture.session(repository)
        await session.load()
        let initial = session.book
        #expect(await session.commit(fixture.command, expectedGeneration: .initial, at: fixture.instant) == false)
        #expect(session.book == initial)
        #expect(session.failure == .save)
    }

    @Test("Lost acknowledgement resolves the exact original receipt")
    func lostAcknowledgement() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSave)
        let session = fixture.session(repository)
        await session.load()
        #expect(await session.commit(fixture.command, expectedGeneration: .initial, at: fixture.instant))
        #expect(session.book?.accounts.count == 1)
        #expect(session.book?.journal.count == 1)
        #expect(session.failure == nil)
        #expect(await session.commit(fixture.command, expectedGeneration: .initial, at: fixture.instant))
        #expect(session.book?.journal.count == 1)
    }

    @Test("Unavailable original lookup stays unknown, including another failed read")
    func unknownOutcome() async throws {
        let fixture = try SessionFixture()
        let repository = try SessionRepository(space: fixture.space, mode: .afterSaveLookupFailure)
        let session = fixture.session(repository)
        await session.load()
        let prior = session.book
        #expect(await session.commit(fixture.command, expectedGeneration: .initial, at: fixture.instant) == false)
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
    func session(_ repository: SessionRepository) -> NativeLedgerSession {
        NativeLedgerSession(
            repository: repository, draftStore: SessionDrafts(), entryDefaultsStore: SessionDefaults(),
            spaceID: space, deviceID: device)
    }
}

private enum SessionFailure: Error { case unavailable }

private actor SessionDefaults: NativeEntryDefaultsStore {
    func read() async throws -> NativeEntryDefaults { try .init() }
    func save(_ value: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults {
        throw SessionFailure.unavailable
    }
}

/// Injected failure seam for UI state tests; real SwiftData acceptance has its own test suite.
private actor SessionRepository: LedgerRepository {
    enum Mode: Hashable, Sendable { case beforeSave, afterSave, afterSaveLookupFailure }
    private var book: LedgerBook
    private let storeID = UUID()
    private let ownerID = EntityID<LocalIdentity>()
    private let mode: Mode
    private var wrote = false

    init(space: SpaceID, mode: Mode) throws {
        book = try LedgerBook(spaceID: space)
        self.mode = mode
    }

    func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        if wrote, mode == .afterSaveLookupFailure { throw SessionFailure.unavailable }
        return try engineRead(book)
    }

    private func engineRead(_ book: LedgerBook) throws -> FinancialEngineRead {
        try .init(ledger: book, basis: .init(
            spaceID: book.spaceID, principal: ownerID, storeID: storeID, storeGeneration: book.generation,
            accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    func commit(
        _ command: LedgerCommand, expectedGeneration: Revision, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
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
