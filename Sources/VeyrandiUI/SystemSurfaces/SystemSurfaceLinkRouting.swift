public import Foundation
public import VeyrandiApplication

/// What the shell does for a system surface link.
public enum SystemSurfaceLinkTarget: Hashable, Sendable {
    /// Selects a root destination with its current stack.
    case root(RootDestination)
    /// Selects the destination of the route and pushes the route.
    case route(ShellRoute)
    /// Presents the Add sheet in the current space.
    case add
    /// Nothing changes.
    case none

    /// The target of a link while `mountedSpaceID` is open. A link for another space is ignored: it never switches
    /// the space and never opens a route of an unmounted ledger.
    public static func resolve(_ link: SystemSurfaceLink, mountedSpaceID: UUID) -> Self {
        if case .add(let space) = link {
            return space == nil || space == mountedSpaceID ? .add : .none
        }
        guard link.spaceID == mountedSpaceID else { return .none }
        let (root, route) = Self.parts(link)
        guard let route else { return .root(root) }
        return .route(route)
    }

    // A flat switch over every link; splitting it would hide the mapping.
    // swiftlint:disable:next cyclomatic_complexity
    private static func parts(_ link: SystemSurfaceLink) -> (RootDestination, ShellRoute?) {
        switch link {
        case .overview: (.overview, nil)
        case .planning: (.planning, nil)
        case .capital: (.capital, nil)
        case .add: (.overview, nil)
        case .budget(let space, let id): (.planning, .budget(root: .planning, spaceID: space, budgetID: id))
        case .upcoming(let space): (.overview, .overview(spaceID: space, .upcoming))
        case .accounts(let space): (.capital, .accounts(root: .capital, spaceID: space))
        case .account(let space, let id): (.capital, .accountUnit(root: .capital, spaceID: space, unitID: id))
        case .trip(let space, let id): (.overview, .overview(spaceID: space, .trip(tripID: id)))
        case .record(let space, let id):
            (.transactions, .transactionEvent(root: .transactions, spaceID: space, eventID: id))
        case .subscription(let space, let id):
            (.planning, .subscription(root: .planning, spaceID: space, ownerID: id))
        }
    }
}

extension SystemSurfaceLink {
    /// The space of the link, or nil for an Add link that does not name one.
    var spaceID: UUID? {
        switch self {
        case .overview(let space), .planning(let space), .upcoming(let space), .capital(let space),
            .accounts(let space):
            space
        case .budget(let space, _), .account(let space, _), .trip(let space, _), .record(let space, _),
            .subscription(let space, _):
            space
        case .add(let space): space
        }
    }
}

extension ShellState {
    /// Asks Add to open a saved draft for review. An open sheet stays, and the draft waits for the next Add sheet, so
    /// raw input is never replaced. It opens behind the app lock cover.
    public func openEntryReview(draftID: UUID) {
        reviewDraftID = draftID
        if sheet == nil { sheet = .add }
    }

    func clearEntryReview() { reviewDraftID = nil }

    /// Opens a system surface link in the mounted space. Navigation happens behind the app lock cover. An open sheet
    /// stays: the Add sheet opens only when no sheet is open, so a draft is never replaced.
    public func open(_ link: SystemSurfaceLink, mountedSpaceID: UUID) {
        switch SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: mountedSpaceID) {
        case .root(let destination): selection = destination
        case .route(let route): open(route)
        case .add: if sheet == nil { sheet = .add }
        case .none: break
        }
    }
}
