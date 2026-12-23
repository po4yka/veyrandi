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
            let system = systemLocale.withFinancialMonths
            let locale = session?.value?.displayLocale(overriding: system) ?? system
            content
                .environment(\.nativeInterfaceSession, session)
                .environment(\.locale, locale)
                .environment(\.calendar, locale.calendar)
        }
    }

    public extension View {
        @MainActor
        func nativeInterface(_ session: NativeInterfaceSession?) -> some View {
            modifier(NativeInterfaceModifier(session: session))
        }
    }
#endif
