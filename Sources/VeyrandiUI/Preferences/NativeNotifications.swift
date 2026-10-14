#if os(iOS)
    public import SwiftUI

    private struct NativeNotificationSessionKey: EnvironmentKey {
        static let defaultValue: NativeNotificationSession? = nil
    }
    public extension EnvironmentValues {
        var nativeNotificationSession: NativeNotificationSession? {
            get { self[NativeNotificationSessionKey.self] }
            set { self[NativeNotificationSessionKey.self] = newValue }
        }
    }
    public extension View {
        @MainActor
        func nativeNotifications(_ session: NativeNotificationSession?) -> some View {
            environment(\.nativeNotificationSession, session)
        }
    }
#endif
