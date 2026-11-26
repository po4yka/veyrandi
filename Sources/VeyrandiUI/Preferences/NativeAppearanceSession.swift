public import Observation
public import VeyrandiApplication

@MainActor
@Observable
public final class NativeAppearanceSession {
    public private(set) var value = NativeAppearancePreferences()
    public private(set) var hasLoaded = false
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failed = false
    private let store: any NativeAppearanceStore
    private var refused: (mode: NativeAppearanceMode, palette: NativePalette, haptics: Bool?)?

    public init(store: any NativeAppearanceStore) { self.store = store }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do { value = try await store.read(); hasLoaded = true; failed = false } catch { failed = true }
    }

    public func retry() async {
        await load()
        guard !failed, let refused else { return }
        await apply(mode: refused.mode, palette: refused.palette, haptics: refused.haptics)
    }

    @discardableResult
    public func apply(mode: NativeAppearanceMode, palette: NativePalette, haptics: Bool? = nil) async -> Bool {
        guard hasLoaded, !isLoading, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            let proposed = NativeAppearancePreferences(
                mode: mode, palette: palette, haptics: haptics ?? value.haptics, revision: value.revision)
            value = try await store.save(proposed, expectedRevision: value.revision)
            failed = false
            refused = nil
            return true
        } catch {
            failed = true
            refused = (mode, palette, haptics)
            return false
        }
    }
}
