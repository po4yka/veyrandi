#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication

    private struct NativeCurrencySessionKey: EnvironmentKey {
        static let defaultValue: NativeCurrencySession? = nil
    }

    public extension EnvironmentValues {
        var nativeCurrencySession: NativeCurrencySession? {
            get { self[NativeCurrencySessionKey.self] }
            set { self[NativeCurrencySessionKey.self] = newValue }
        }
    }

    public extension View {
        @MainActor
        func nativeCurrency(_ session: NativeCurrencySession?) -> some View {
            environment(\.nativeCurrencySession, session)
        }
    }
#endif
