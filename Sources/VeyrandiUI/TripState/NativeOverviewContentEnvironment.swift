#if os(iOS)
    public import SwiftUI

    private struct NativeOverviewContentSessionKey: EnvironmentKey {
        static let defaultValue: NativeOverviewContentSession? = nil
    }

    public extension EnvironmentValues {
        var nativeOverviewContentSession: NativeOverviewContentSession? {
            get { self[NativeOverviewContentSessionKey.self] }
            set { self[NativeOverviewContentSessionKey.self] = newValue }
        }
    }

    public extension View {
        func nativeOverviewContent(_ session: NativeOverviewContentSession?) -> some View {
            environment(\.nativeOverviewContentSession, session)
        }
    }
#endif
