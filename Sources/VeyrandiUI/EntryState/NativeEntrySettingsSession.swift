public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeEntrySettingsSession {
    public private(set) var value: NativeEntryDefaults?
    public private(set) var busy = false
    public private(set) var failed = false
    private let store: any NativeEntryDefaultsStore
    private var queued: Proposal?
    public typealias Proposal = (NativeEntryDefaults) throws -> NativeEntryDefaults

    public init(store: any NativeEntryDefaultsStore) { self.store = store }

    public func load() async {
        guard !busy else { return }
        busy = true
        defer { finish() }
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    @discardableResult
    public func applyMode(_ mode: NativeEntryMode) async -> Bool {
        await save { try $0.with(mode: mode) }
    }

    @discardableResult
    public func apply(_ change: @escaping Proposal) async -> Bool {
        await save(change)
    }

    @discardableResult
    public func selectAccount(_ unit: ScopedReference<AccountUnit>?, in book: LedgerBook) async -> Bool {
        await save { try $0.selecting(unit, in: book) }
    }

    private func save(_ proposal: @escaping Proposal) async -> Bool {
        guard value != nil else {
            failed = true
            return false
        }
        queued = queued.map { prior in { try proposal(prior($0)) } } ?? proposal
        return await drain()
    }

    private func drain() async -> Bool {
        guard !busy, queued != nil else { return true }
        busy = true
        return await run()
    }

    private func run() async -> Bool {
        defer { busy = false }
        var saved = true
        while let next = queued {
            queued = nil
            saved = await write(next)
            if !saved, let newer = queued { queued = { try newer(next($0)) } }
        }
        return saved
    }

    private func finish() {
        guard queued != nil else { busy = false; return }
        Task { await run() }
    }

    private func write(_ proposal: Proposal) async -> Bool {
        do {
            let current = try await store.read()
            self.value = try await store.save(proposal(current), expectedRevision: current.revision)
            failed = false
            return true
        } catch {
            failed = true
            return false
        }
    }
}
