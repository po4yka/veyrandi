public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeOverviewSnapshotSession {
    public private(set) var snapshot: NativeOverviewSnapshot?
    public var selectedDay: FinancialDate?

    public init() {}

    public func publish(_ snapshot: NativeOverviewSnapshot?) {
        self.snapshot = snapshot
    }
}

extension SpaceID {
    func overviewRoute(_ overview: OverviewRoute) -> ShellRoute {
        .overview(spaceID: rawValue, overview)
    }

    func overviewRoute(in root: RootDestination, _ overview: OverviewRoute) -> ShellRoute {
        switch root {
        case .analytics: .analytics(.overview(spaceID: rawValue, overview))
        case .planning: .planningOverview(spaceID: rawValue, overview)
        default: overviewRoute(overview)
        }
    }
}
