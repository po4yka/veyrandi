import Foundation
import VeyrandiApplication
import VeyrandiPresentation
#if os(iOS)
    import SwiftUI
    import UIKit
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

    static func markAssetName(for palette: NativePalette) -> String {
        assetName(for: palette).replacingOccurrences(of: "Tint", with: "Mark")
    }

    static func solidAssetName(for palette: NativePalette) -> String {
        assetName(for: palette).replacingOccurrences(of: "Tint", with: "Solid")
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
            Color(assetName(for: palette), bundle: Bundle.presentation)
        }

        @MainActor
        static func ink(for palette: NativePalette) -> Color {
            Color(inkAssetName(for: palette), bundle: Bundle.presentation)
        }

        static let destructive = Color(uiColor: .systemRed)

        @MainActor
        static func solid(for palette: NativePalette) -> Color {
            Color(solidAssetName(for: palette), bundle: Bundle.presentation)
        }

        @MainActor
        static func darkSidebar(for palette: NativePalette) -> Color {
            solid(for: palette == .slate ? .graphite : palette)
        }
    #endif
}

#if os(iOS)
    struct ShellSwitchStyle: ToggleStyle {
        @Environment(\.nativePalette) private var palette

        func makeBody(configuration: Configuration) -> some View {
            Toggle(configuration).tint(ShellTint.solid(for: palette))
        }
    }

    struct ShellChipToggleStyle: ToggleStyle {
        func makeBody(configuration: Configuration) -> some View {
            Button {
                configuration.isOn.toggle()
            } label: {
                configuration.label
            }
            .buttonStyle(ActionCapsuleButtonStyle(selected: configuration.isOn))
            .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
        }
    }

    private struct ShellTintInkModifier: ViewModifier {
        @Environment(\.nativePalette) private var palette
        @Environment(\.isEnabled) private var isEnabled
        let overspend: Bool

        private var ink: Color {
            overspend ? Color("OverviewOnIdentity", bundle: .presentation) : ShellTint.ink(for: palette)
        }

        func body(content: Content) -> some View {
            content.foregroundStyle(isEnabled ? AnyShapeStyle(ink) : AnyShapeStyle(Lumen.secondaryInk))
        }
    }

    extension View {
        func shellTintInk(overspend: Bool = false) -> some View {
            modifier(ShellTintInkModifier(overspend: overspend))
        }
    }
#endif
