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
    /// The choice of the last save that the store refused, until a save goes through.
    private var refused: (language: NativeInterfaceLanguage, regionCode: String?, weekStart: NativeWeekStart?)?

    public init(store: any NativeInterfaceStore) { self.store = store }
    public var hasLoaded: Bool { value != nil }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    /// Reads the stored settings, then saves the choice that the store refused, on the revision of that read.
    /// With no refused choice it only reads.
    public func retry() async {
        await load()
        guard !failed, let refused else { return }
        await apply(language: refused.language, regionCode: refused.regionCode, weekStart: refused.weekStart)
    }

    @discardableResult
    public func apply(
        language: NativeInterfaceLanguage, regionCode: String?, weekStart: NativeWeekStart? = nil
    ) async -> Bool {
        guard let current = value, !isLoading, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        // A choice that is not valid is not kept: a retry would refuse it again.
        guard
            let proposed = try? NativeInterfacePreferences(
                language: language, regionCode: regionCode, weekStart: weekStart ?? current.weekStart,
                revision: current.revision)
        else {
            failed = true
            return false
        }
        do {
            value = try await store.save(proposed, expectedRevision: current.revision)
            failed = false
            refused = nil
            return true
        } catch {
            failed = true
            refused = (language, regionCode, weekStart)
            return false
        }
    }
}
