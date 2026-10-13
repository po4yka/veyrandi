public import VeyrandiCore

public enum NativeAppearanceMode: String, CaseIterable, Hashable, Sendable {
    case system, light, dark
}

public enum NativePalette: String, CaseIterable, Hashable, Sendable {
    case harbor, lagoon, verdant, twilight, copper
}

/// Person-owned presentation choices. These do not change ledger values or access authority.
public struct NativeAppearancePreferences: Hashable, Sendable {
    public let mode: NativeAppearanceMode
    public let palette: NativePalette
    public let revision: Revision

    public init(
        mode: NativeAppearanceMode = .system, palette: NativePalette = .harbor, revision: Revision = .initial
    ) {
        self.mode = mode
        self.palette = palette
        self.revision = revision
    }
}

public protocol NativeAppearanceStore: Sendable {
    func read() async throws -> NativeAppearancePreferences
    func save(_ value: NativeAppearancePreferences, expectedRevision: Revision) async throws
        -> NativeAppearancePreferences
}
