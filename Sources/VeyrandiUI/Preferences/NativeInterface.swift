#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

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
        let opening: NativeInterfacePreferences?
        @Environment(\.locale) private var systemLocale
        @Environment(\.layoutDirection) private var systemDirection

        func body(content: Content) -> some View {
            let system = systemLocale.withFinancialMonths
            let locale = (session?.value ?? opening)?.displayLocale(overriding: system) ?? system
            content
                .environment(\.nativeInterfaceSession, session)
                .environment(\.locale, locale)
                .environment(\.calendar, locale.calendar)
                .environment(\.layoutDirection, systemDirection.following(locale, over: system))
        }
    }

    public extension View {
        @MainActor
        func nativeInterface(
            _ session: NativeInterfaceSession?, opening: NativeInterfacePreferences? = nil
        ) -> some View {
            modifier(NativeInterfaceModifier(session: session, opening: opening))
        }
    }
#endif
