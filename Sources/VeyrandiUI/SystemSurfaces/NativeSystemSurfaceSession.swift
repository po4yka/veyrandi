public import Observation
public import VeyrandiApplication

/// The person's choices for widgets, the Live Activity, and upcoming-payment reminders. The app persists them.
@MainActor
@Observable
public final class NativeSystemSurfaceSession {
    public var preferences: SystemSurfacePreferences

    public init(preferences: SystemSurfacePreferences = .fresh) {
        self.preferences = preferences
    }
}

#if os(iOS)
    public import SwiftUI

    private struct NativeSystemSurfaceSessionKey: EnvironmentKey {
        static let defaultValue: NativeSystemSurfaceSession? = nil
    }
    public extension EnvironmentValues {
        var nativeSystemSurfaceSession: NativeSystemSurfaceSession? {
            get { self[NativeSystemSurfaceSessionKey.self] }
            set { self[NativeSystemSurfaceSessionKey.self] = newValue }
        }
    }
    public extension View {
        @MainActor
        func nativeSystemSurfaces(_ session: NativeSystemSurfaceSession?) -> some View {
            environment(\.nativeSystemSurfaceSession, session)
        }
    }
#endif
