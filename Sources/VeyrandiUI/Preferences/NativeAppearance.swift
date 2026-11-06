#if os(iOS)
    public import SwiftUI
    import UIKit
    public import VeyrandiApplication

    private struct NativeAppearanceSessionKey: EnvironmentKey {
        static let defaultValue: NativeAppearanceSession? = nil
    }

    public extension EnvironmentValues {
        @Entry var nativePalette: NativePalette = .slate
        @Entry var nativeAppearanceMode: NativeAppearanceMode = .system

        var nativeAppearanceSession: NativeAppearanceSession? {
            get { self[NativeAppearanceSessionKey.self] }
            set { self[NativeAppearanceSessionKey.self] = newValue }
        }
    }

    extension NativeAppearanceMode {
        var userInterfaceStyle: UIUserInterfaceStyle {
            switch self {
            case .system: .unspecified
            case .light: .light
            case .dark: .dark
            }
        }
    }

    private struct NativeAppearanceModifier: ViewModifier {
        let session: NativeAppearanceSession?
        func body(content: Content) -> some View {
            let value = session?.value ?? NativeAppearancePreferences()
            return
                content
                .environment(\.nativeAppearanceSession, session)
                .environment(\.nativePalette, value.palette)
                .environment(\.nativeAppearanceMode, value.mode)
                .environment(\.nativeHapticsEnabled, value.haptics)
                .background {
                    NativeWindowAppearance(mode: value.mode)
                        .frame(width: 0, height: 0)
                        .accessibilityHidden(true)
                }
                .tint(ShellTint.color(for: value.palette))
        }
    }

    /// Keeps the stateful SwiftUI hierarchy intact while its own scene window applies the accepted mode.
    private struct NativeWindowAppearance: UIViewRepresentable {
        let mode: NativeAppearanceMode

        func makeUIView(context: Context) -> NativeAppearanceAnchorView {
            let view = NativeAppearanceAnchorView()
            view.isUserInteractionEnabled = false
            view.mode = mode
            return view
        }

        func updateUIView(_ view: NativeAppearanceAnchorView, context: Context) {
            view.mode = mode
        }
    }

    private final class NativeAppearanceAnchorView: UIView {
        var mode: NativeAppearanceMode = .system {
            didSet { applyMode() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            applyMode()
        }

        private func applyMode() {
            guard let window, window.overrideUserInterfaceStyle != mode.userInterfaceStyle else { return }
            window.overrideUserInterfaceStyle = mode.userInterfaceStyle
        }
    }

    public extension View {
        /// Applies accepted person-owned choices to the scene, its sheets and the privacy-window anchor.
        @MainActor
        func nativeAppearance(_ session: NativeAppearanceSession?) -> some View {
            modifier(NativeAppearanceModifier(session: session))
        }
    }
#endif
