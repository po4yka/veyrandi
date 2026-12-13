public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeEntrySettingsSession {
    public private(set) var value: NativeEntryDefaults?
    public private(set) var busy = false
    public private(set) var failed = false
    private let store: any NativeEntryDefaultsStore

    public init(store: any NativeEntryDefaultsStore) { self.store = store }

    public func load() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    @discardableResult
    public func applyMode(_ mode: NativeEntryMode) async -> Bool {
        await save { try $0.with(mode: mode) }
    }

    @discardableResult
    public func apply(_ change: (NativeEntryDefaults) throws -> NativeEntryDefaults) async -> Bool {
        await save(change)
    }

    @discardableResult
    public func selectAccount(_ unit: ScopedReference<AccountUnit>?, in book: LedgerBook) async -> Bool {
        await save { try $0.selecting(unit, in: book) }
    }

    private func save(_ proposal: (NativeEntryDefaults) throws -> NativeEntryDefaults) async -> Bool {
        guard !busy, value != nil else {
            failed = true
            return false
        }
        busy = true
        defer { busy = false }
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
