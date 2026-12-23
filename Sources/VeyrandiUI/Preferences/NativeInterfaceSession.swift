public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor
@Observable
public final class NativeInterfaceSession {
    public private(set) var value: NativeInterfacePreferences?
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failed = false
    private let store: any NativeInterfaceStore
    private var refused: (language: AppLanguage?, regionCode: String?, weekStart: NativeWeekStart?)?

    public init(store: any NativeInterfaceStore) { self.store = store }
    public var hasLoaded: Bool { value != nil }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    public func retry() async {
        await load()
        guard !failed, let refused else { return }
        await apply(language: refused.language, regionCode: refused.regionCode, weekStart: refused.weekStart)
    }

    @discardableResult
    public func apply(
        language: AppLanguage?, regionCode: String?, weekStart: NativeWeekStart? = nil
    ) async -> Bool {
        guard let current = value, !isLoading, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        let proposed: NativeInterfacePreferences
        do {
            proposed = try NativeInterfacePreferences(
                language: language, regionCode: regionCode, weekStart: weekStart ?? current.weekStart,
                revision: current.revision)
        } catch {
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
