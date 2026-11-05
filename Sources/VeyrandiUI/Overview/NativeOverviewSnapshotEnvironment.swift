#if os(iOS)
    public import SwiftUI

    public extension EnvironmentValues {
        /// The published Overview result that pushed Overview pages read.
        /// The root whose stack holds the reused Overview pages.
        @Entry var nativeOverviewRouteRoot = RootDestination.overview
        @Entry var nativeOverviewSnapshotSession: NativeOverviewSnapshotSession?
    }

    public extension View {
        func nativeOverviewSnapshots(_ session: NativeOverviewSnapshotSession?) -> some View {
            environment(\.nativeOverviewSnapshotSession, session)
        }
    }
#endif
