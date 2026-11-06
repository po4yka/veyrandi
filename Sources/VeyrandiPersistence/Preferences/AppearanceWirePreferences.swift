import VeyrandiApplication
import VeyrandiCore

struct AppearanceWirePreferences: Codable {
    let format: String
    let mode: String
    let palette: String
    let haptics: Bool
    let revision: UInt64

    init(_ value: NativeAppearancePreferences) {
        format = "veyrandi-appearance"
        mode = value.mode.rawValue
        palette = value.palette.rawValue
        haptics = value.haptics
        revision = value.revision.rawValue
    }

    func value() throws -> NativeAppearancePreferences {
        guard format == "veyrandi-appearance", let mode = NativeAppearanceMode(rawValue: mode),
            let palette = NativePalette(rawValue: palette)
        else { throw LedgerPersistenceError.invalidArchive }
        return .init(mode: mode, palette: palette, haptics: haptics, revision: .init(revision))
    }
}
