import VeyrandiApplication
#if os(iOS)
    import SwiftUI
#endif

enum ShellTint {
    static func assetName(for palette: NativePalette) -> String {
        switch palette {
        case .slate: "ShellTint"
        case .sage: "ShellSageTint"
        case .stone: "ShellStoneTint"
        case .graphite: "ShellGraphiteTint"
        }
    }

    static func inkAssetName(for palette: NativePalette) -> String {
        switch palette {
        case .slate: "ShellTintInk"
        case .sage: "ShellSageTintInk"
        case .stone: "ShellStoneTintInk"
        case .graphite: "ShellGraphiteTintInk"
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
