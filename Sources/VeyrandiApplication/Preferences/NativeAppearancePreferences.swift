public import VeyrandiCore

public enum NativeAppearanceMode: String, CaseIterable, Hashable, Sendable {
    case system, light, dark
}

/// The palettes of docs/design/color-tokens.json, in its order; the first is the default (DESIGN.md section 9).
public enum NativePalette: String, CaseIterable, Hashable, Sendable, Codable {
    case slate, sage, stone, graphite
}

/// Person-owned presentation choices. These do not change ledger values or access authority.
public struct NativeAppearancePreferences: Hashable, Sendable {
    public let mode: NativeAppearanceMode
    public let palette: NativePalette
    /// The results of DESIGN.md section 10 play a haptic. Native controls keep their own feedback.
    public let haptics: Bool
    public let revision: Revision

    public init(
        mode: NativeAppearanceMode = .system, palette: NativePalette = .slate, haptics: Bool = true,
        revision: Revision = .initial
    ) {
        self.mode = mode
        self.palette = palette
        self.haptics = haptics
        self.revision = revision
    }
}

public protocol NativeAppearanceStore: Sendable {
    func read() async throws -> NativeAppearancePreferences
    func save(_ value: NativeAppearancePreferences, expectedRevision: Revision) async throws
        -> NativeAppearancePreferences
}
