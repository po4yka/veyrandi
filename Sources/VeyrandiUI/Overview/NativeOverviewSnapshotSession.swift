public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// The Overview result that the Overview root published last. The root is the only writer. A pushed Overview page
/// reads it and resolves its own subject, so a recalculation of the same month refreshes the page instead of
/// popping it.
@MainActor @Observable
public final class NativeOverviewSnapshotSession {
    public private(set) var snapshot: NativeOverviewSnapshot?
    /// A day chosen in the day list of the month. The daily chart adopts it as its selection and clears it.
    public var selectedDay: FinancialDate?

    public init() {}

    /// Publishes the current result, or `nil` when the root has no result for its month.
    public func publish(_ snapshot: NativeOverviewSnapshot?) {
        self.snapshot = snapshot
    }
}

extension SpaceID {
    /// The shell route of an Overview page in this space.
    func overviewRoute(_ overview: OverviewRoute) -> ShellRoute {
        .overview(spaceID: rawValue, overview)
    }

    /// The same page in the stack of `root`. A page that Analytics reuses stays in the Analytics stack.
    func overviewRoute(in root: RootDestination, _ overview: OverviewRoute) -> ShellRoute {
        switch root {
        case .analytics: .analytics(.overview(spaceID: rawValue, overview))
        case .planning: .planningOverview(spaceID: rawValue, overview)
        default: overviewRoute(overview)
        }
    }
}
