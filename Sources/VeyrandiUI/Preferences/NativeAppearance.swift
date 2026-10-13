#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication

    private struct NativeAppearanceSessionKey: EnvironmentKey {
        static let defaultValue: NativeAppearanceSession? = nil
    }

    public extension EnvironmentValues {
        @Entry var nativePalette: NativePalette = .harbor
        @Entry var nativeAppearanceMode: NativeAppearanceMode = .system

        var nativeAppearanceSession: NativeAppearanceSession? {
            get { self[NativeAppearanceSessionKey.self] }
            set { self[NativeAppearanceSessionKey.self] = newValue }
        }
    }

    extension NativeAppearanceMode {
        var colorScheme: ColorScheme? {
            switch self {
            case .system: nil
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
                .preferredColorScheme(value.mode.colorScheme)
                .tint(ShellTint.color(for: value.palette))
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
