public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Publishes only accepted entry preferences. Financial account validity is checked before saving.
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
    public func apply(mode: NativeEntryMode, unit: ScopedReference<AccountUnit>?, in book: LedgerBook) async -> Bool {
        guard !busy, let value else { return false }
        busy = true
        defer { busy = false }
        do {
            let proposal = try NativeEntryDefaults(
                mode: mode, defaultUnits: value.defaultUnits, revision: value.revision
            ).selecting(unit, in: book)
            self.value = try await store.save(proposal, expectedRevision: value.revision)
            failed = false
            return true
        } catch {
            failed = true
            return false
        }
    }
}
