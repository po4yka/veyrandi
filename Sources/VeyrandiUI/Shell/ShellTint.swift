import VeyrandiApplication
#if os(iOS)
    import SwiftUI
#endif

/// Canonical palette colors. Existing Harbor assets keep their original identities.
enum ShellTint {
    static func assetName(for palette: NativePalette) -> String {
        switch palette {
        case .harbor: "ShellTint"
        case .lagoon: "ShellLagoonTint"
        case .verdant: "ShellVerdantTint"
        case .twilight: "ShellTwilightTint"
        case .copper: "ShellCopperTint"
        }
    }

    static func inkAssetName(for palette: NativePalette) -> String {
        switch palette {
        case .harbor: "ShellTintInk"
        case .lagoon: "ShellLagoonTintInk"
        case .verdant: "ShellVerdantTintInk"
        case .twilight: "ShellTwilightTintInk"
        case .copper: "ShellCopperTintInk"
        }
    }

    #if os(iOS)
        @MainActor
        static func color(for palette: NativePalette) -> Color {
            Color(assetName(for: palette), bundle: VeyrandiTypography.localizationBundle)
        }

        @MainActor
        static func ink(for palette: NativePalette) -> Color {
            Color(inkAssetName(for: palette), bundle: VeyrandiTypography.localizationBundle)
        }
    #endif
}
