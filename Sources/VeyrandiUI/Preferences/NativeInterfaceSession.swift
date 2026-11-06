public import Observation
public import VeyrandiApplication

/// Publishes only accepted language/region preferences. A failed read has no invented saved selection.
@MainActor
@Observable
public final class NativeInterfaceSession {
    public private(set) var value: NativeInterfacePreferences?
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failed = false
    private let store: any NativeInterfaceStore

    public init(store: any NativeInterfaceStore) { self.store = store }
    public var hasLoaded: Bool { value != nil }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    @discardableResult
    public func apply(
        language: NativeInterfaceLanguage, regionCode: String?, weekStart: NativeWeekStart? = nil
    ) async -> Bool {
        guard let current = value, !isLoading, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            let proposed = try NativeInterfacePreferences(
                language: language, regionCode: regionCode, weekStart: weekStart ?? current.weekStart,
                revision: current.revision)
            value = try await store.save(proposed, expectedRevision: current.revision)
            failed = false
            return true
        } catch {
            failed = true
            return false
        }
    }
}
