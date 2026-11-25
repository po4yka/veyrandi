#if os(iOS)
    public import SwiftUI

    public extension EnvironmentValues {
        @Entry var nativeOverviewRouteRoot = RootDestination.overview
        @Entry var nativeOverviewSnapshotSession: NativeOverviewSnapshotSession?
    }

    public extension View {
        func nativeOverviewSnapshots(_ session: NativeOverviewSnapshotSession?) -> some View {
            environment(\.nativeOverviewSnapshotSession, session)
        }
    }
#endif
