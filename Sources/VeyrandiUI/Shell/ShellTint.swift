import VeyrandiApplication
#if os(iOS)
    import SwiftUI
#endif

/// Palette tint colors from docs/design/color-tokens.json, written by tools/color_tokens.py. The default
/// palette uses ShellTint and ShellTintInk; another palette adds its name. Each set has light, dark, and
/// high-contrast light and dark values.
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
