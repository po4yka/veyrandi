public import VeyrandiCore

public enum NativeAppearanceMode: String, CaseIterable, Hashable, Sendable {
    case system, light, dark
}

public enum NativePalette: String, CaseIterable, Hashable, Sendable, Codable {
    case slate, sage, stone, graphite
}

public struct NativeAppearancePreferences: Hashable, Sendable {
    public let mode: NativeAppearanceMode
    public let palette: NativePalette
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
