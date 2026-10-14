#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication

    private struct NativeInterfaceSessionKey: EnvironmentKey {
        static let defaultValue: NativeInterfaceSession? = nil
    }

    public extension EnvironmentValues {
        var nativeInterfaceSession: NativeInterfaceSession? {
            get { self[NativeInterfaceSessionKey.self] }
            set { self[NativeInterfaceSessionKey.self] = newValue }
        }
    }

    private struct NativeInterfaceModifier: ViewModifier {
        let session: NativeInterfaceSession?
        @Environment(\.locale) private var systemLocale

        func body(content: Content) -> some View {
            content
                .environment(\.nativeInterfaceSession, session)
                .environment(\.locale, session?.value?.displayLocale(overriding: systemLocale) ?? systemLocale)
        }
    }

    public extension View {
        /// Applies accepted display choices while preserving the root, routes, drafts and privacy anchor identity.
        @MainActor
        func nativeInterface(_ session: NativeInterfaceSession?) -> some View {
            modifier(NativeInterfaceModifier(session: session))
        }
    }
#endif
