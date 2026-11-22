public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

/// What the shell does for a system surface link.
public enum SystemSurfaceLinkTarget: Hashable, Sendable {
    /// Selects a root destination with its current stack.
    case root(RootDestination)
    /// Shows Planning at its root, where the agenda of upcoming payments comes first.
    case planningAgenda
    /// Shows Overview at its root for the calendar month that starts on the date.
    case overviewMonth(FinancialDate)
    /// Opens another space of this device. The link opens when that space is mounted.
    case space(UUID)
    /// Selects the destination of the route and pushes the route.
    case route(ShellRoute)
    /// Presents the Add sheet in the current space.
    case add
    /// Nothing changes.
    case none

    /// The target of a link while `mountedSpaceID` is open. A link for a space in `otherSpaces` switches the space
    /// first, unless `keepsSpace` holds it, for example while a sheet is open. A link never opens a route of an
    /// unmounted ledger, and a link for an unknown space is ignored.
    public static func resolve(
        _ link: SystemSurfaceLink, mountedSpaceID: UUID, otherSpaces: Set<UUID> = [], keepsSpace: Bool = false
    ) -> Self {
        if let space = link.spaceID, space != mountedSpaceID {
            return otherSpaces.contains(space) && !keepsSpace ? .space(space) : .none
        }
        if case .add = link { return .add }
        if case .upcoming = link { return .planningAgenda }
        if case .overview(_, let month?) = link { return .overviewMonth(month) }
        let (root, route) = Self.parts(link)
        guard let route else { return .root(root) }
        return .route(route)
    }

    /// Nil means retry when a sheet closes, a save or load ends, or the book list arrives.
    public static func resolveWhenReady(
        _ link: SystemSurfaceLink, mountedSpaceID: UUID, otherSpaces: Set<UUID>?, canLeaveSpace: Bool
    ) -> Self? {
        if let space = link.spaceID, space != mountedSpaceID {
            guard canLeaveSpace, let otherSpaces else { return nil }
            return resolve(link, mountedSpaceID: mountedSpaceID, otherSpaces: otherSpaces)
        }
        return resolve(link, mountedSpaceID: mountedSpaceID)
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
        case .upcoming: (.planning, nil)
        case .accounts(let space): (.capital, .accounts(root: .capital, spaceID: space))
        case .account(let space, let id): (.capital, .accountUnit(root: .capital, spaceID: space, unitID: id))
        case .trip(let space, let id): (.overview, .overview(spaceID: space, .trip(tripID: id)))
        case .record(let space, let id):
            (.transactions, .transactionEvent(root: .transactions, spaceID: space, eventID: id))
        case .subscription(let space, let id):
            (.planning, .subscription(root: .planning, spaceID: space, ownerID: id))
        case .purchaseWait(let space, let id):
            (.planning, .purchaseFocus(root: .planning, spaceID: space, focus: .wait(id)))
        case .purchaseReview(let space, let id):
            (.planning, .purchaseFocus(root: .planning, spaceID: space, focus: .review(id)))
        }
    }
}

extension SystemSurfaceLink {
    /// The space of the link, or nil for an Add link that does not name one.
    public var spaceID: UUID? {
        switch self {
        case .overview(let space, _): space
        case .planning(let space), .upcoming(let space), .capital(let space), .accounts(let space):
            space
        case .budget(let space, _), .account(let space, _), .trip(let space, _), .record(let space, _),
            .subscription(let space, _), .purchaseWait(let space, _), .purchaseReview(let space, _):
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
    /// A month outside `book` keeps the shown month, because Overview offers no way back from it.
    public func open(_ link: SystemSurfaceLink, mountedSpaceID: UUID, book: LedgerBook? = nil) {
        switch SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: mountedSpaceID) {
        case .root(let destination): selection = destination
        case .planningAgenda:
            selection = .planning
            setPath([], for: .planning)
        case .overviewMonth(let month):
            selection = .overview
            setPath([], for: .overview)
            if Self.canShow(month, book: book), let date = Self.date(of: month) { overviewMonth = date }
        case .route(let route):
            // A trashed or missing record leaves a gap, never an empty page: the tab opens at its root.
            if let book, !Self.exists(link, in: book) {
                selection = Self.root(of: route)
                setPath([], for: selection)
            } else {
                open(route)
            }
        case .add: if sheet == nil { sheet = .add }
        case .space, .none: break
        }
    }

    private static func root(of route: ShellRoute) -> RootDestination {
        switch route {
        case .budget(let root, _, _), .accountUnit(let root, _, _), .transactionEvent(let root, _, _): root
        default: .overview
        }
    }

    /// Whether the record, account or budget of a link is in `book` and active. Other links are not checked.
    private static func exists(_ link: SystemSurfaceLink, in book: LedgerBook) -> Bool {
        switch link {
        case .record(_, let id): book.events.contains { $0.id.rawValue == id && $0.metadata.state.isActive }
        case .account(_, let id): book.units.contains { $0.id.rawValue == id && $0.metadata.state.isActive }
        case .budget(_, let id):
            book.planning.budgets.contains { $0.budget.id.rawValue == id && $0.budget.metadata.state.isActive }
        default: true
        }
    }

    private static func canShow(_ month: FinancialDate, book: LedgerBook?) -> Bool {
        let now = Calendar.current.dateComponents([.year, .month], from: Date())
        let today = (now.year ?? 0) * 12 + (now.month ?? 0)
        let dates = (book?.events.map(\.dates.financialDate) ?? []) + (book?.openings.map(\.date) ?? [])
        let months = dates.map { $0.year * 12 + $0.month } + [today]
        return ((months.min() ?? today)...(months.max() ?? today)).contains(month.year * 12 + month.month)
    }

    private static func date(of month: FinancialDate) -> Date? {
        NativeStoryMonth(containing: month).displayDate(in: .current)
    }
}
