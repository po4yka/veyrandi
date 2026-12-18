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
        let accepted = await session.applyMode(.amountFirst)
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
        let accepted = await session.applyMode(.fullForm)
        #expect(!accepted)
        #expect(session.failed)
        #expect(session.value?.mode == .chooseMethod)
        #expect(try await store.read().mode == .chooseMethod)
        #expect(book.events.isEmpty)
    }

    @Test func lastModeWinsAfterSlowFailedWrite() async throws {
        let store = try EntrySettingsStore()
        let session = NativeEntrySettingsSession(store: store)
        await session.load()
        await store.holdAndFailNextWrite()
        let running = Task { await session.applyMode(.fullForm) }
        for _ in 0..<10_000 where !(await store.holding) { await Task.yield() }
        #expect(await store.holding)
        #expect(await session.applyMode(.amountFirst))
        await store.release()
        #expect(await running.value)
        #expect(session.value?.mode == .amountFirst)
        #expect(try await store.read().mode == .amountFirst)
        #expect(await store.attempts == 2)
        #expect(!session.failed && !session.busy)
    }

    @Test func changesToTwoFieldsDuringOneWriteAreBothSaved() async throws {
        let store = try EntrySettingsStore()
        let session = NativeEntrySettingsSession(store: store)
        await session.load()
        await store.holdAndFailNextWrite()
        let running = Task { await session.applyMode(.fullForm) }
        for _ in 0..<10_000 where !(await store.holding) { await Task.yield() }
        #expect(await store.holding)
        #expect(await session.apply { try $0.with(arithmetic: true) })
        #expect(await session.apply { try $0.with(keypad: .calculator) })
        await store.release()
        #expect(await running.value)
        let saved = try await store.read()
        #expect(saved.arithmetic && saved.keypad == .calculator)
        #expect(saved.mode == .fullForm)
        #expect(await store.attempts == 2)
    }
}

private actor EntrySettingsStore: NativeEntryDefaultsStore {
    private var value: NativeEntryDefaults
    private var reject = false
    private var failNext = false
    private var gate: CheckedContinuation<Void, Never>?
    private(set) var holding = false
    private(set) var attempts = 0
    init() throws { value = try .init() }
    func rejectWrites() { reject = true }
    func holdAndFailNextWrite() { failNext = true; holding = false }
    func release() { gate?.resume(); gate = nil }
    func read() async throws -> NativeEntryDefaults { value }
    func save(_ candidate: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults {
        attempts += 1
        if failNext {
            failNext = false
            holding = true
            await withCheckedContinuation { gate = $0 }
            holding = false
            throw DomainValidationError.conflict
        }
        if reject { throw DomainValidationError.conflict }
        guard value.revision == expectedRevision else { throw DomainValidationError.conflict }
        value = candidate
        return value
    }
}
