import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeEntrySettingsSessionTests {
    @Test func publishedModeFollowsAcceptance() async throws {
        let store = try EntrySettingsStore()
        let session = NativeEntrySettingsSession(store: store)
        await session.load()
        let book = try LedgerBook(spaceID: SpaceID())
        let accepted = await session.apply(mode: .amountFirst, unit: nil, in: book)
        #expect(accepted)
        #expect(session.value?.mode == .amountFirst)
        #expect(try await store.read().mode == .amountFirst)
    }

    @Test func failedWriteRetainsAcceptedPreference() async throws {
        let store = try EntrySettingsStore()
        let session = NativeEntrySettingsSession(store: store)
        await session.load()
        await store.rejectWrites()
        let book = try LedgerBook(spaceID: SpaceID())
        let accepted = await session.apply(mode: .fullForm, unit: nil, in: book)
        #expect(!accepted)
        #expect(session.failed)
        #expect(session.value?.mode == .chooseMethod)
        #expect(try await store.read().mode == .chooseMethod)
        #expect(book.events.isEmpty)
    }
}

private actor EntrySettingsStore: NativeEntryDefaultsStore {
    private var value: NativeEntryDefaults
    private var reject = false
    init() throws { value = try .init() }
    func rejectWrites() { reject = true }
    func read() async throws -> NativeEntryDefaults { value }
    func save(_ candidate: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults {
        if reject { throw DomainValidationError.conflict }
        guard value.revision == expectedRevision else { throw DomainValidationError.conflict }
        value = candidate
        return value
    }
}
