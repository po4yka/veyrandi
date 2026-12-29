public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public enum SystemSurfaceLinkTarget: Hashable, Sendable {
    case root(RootDestination)
    case planningAgenda
    case overviewMonth(FinancialDate)
    case space(UUID)
    case route(ShellRoute)
    case add
    case none

    public static func resolve(
        _ link: SystemSurfaceLink, mountedSpaceID: UUID, otherSpaces: Set<UUID> = [], keepsSpace: Bool = false
    ) -> Self {
        if let space = link.spaceID, space != mountedSpaceID {
            return otherSpaces.contains(space) && !keepsSpace ? .space(space) : .none
        }
        if case .add = link { return .add }
        if case .upcoming = link { return .planningAgenda }
        if case .overview(_, let month?) = link { return .overviewMonth(month) }
        let (root, route) = Self.parts(link, mountedSpaceID: mountedSpaceID)
        guard let route else { return .root(root) }
        return .route(route)
    }

    public static func resolveWhenReady(
        _ link: SystemSurfaceLink, mountedSpaceID: UUID, otherSpaces: Set<UUID>?, canLeaveSpace: Bool
    ) -> Self? {
        if let space = link.spaceID, space != mountedSpaceID {
            guard canLeaveSpace, let otherSpaces else { return nil }
            return resolve(link, mountedSpaceID: mountedSpaceID, otherSpaces: otherSpaces)
        }
        return resolve(link, mountedSpaceID: mountedSpaceID)
    }

    private static func parts(_ link: SystemSurfaceLink, mountedSpaceID: UUID) -> (RootDestination, ShellRoute?) {
        (root(of: link), route(of: link, mountedSpaceID: mountedSpaceID))
    }

    private static func root(of link: SystemSurfaceLink) -> RootDestination {
        switch link {
        case .overview, .add, .trip: .overview
        case .planning, .upcoming, .budget, .goal, .subscription, .purchaseWait, .purchaseReview, .shoppingList,
            .weekendWindow:
            .planning
        case .capital, .accounts, .account: .capital
        case .record: .transactions
        }
    }

    private static func route(of link: SystemSurfaceLink, mountedSpaceID: UUID) -> ShellRoute? {
        switch link {
        case .overview, .planning, .capital, .accounts, .add, .upcoming: nil
        case .budget(let space, let id): .budget(root: .planning, spaceID: space, budgetID: id)
        case .account(let space, let id): .accountUnit(root: .capital, spaceID: space, unitID: id)
        case .goal(let space, let id): .goal(root: .planning, spaceID: space, goalID: id)
        case .trip(let space, let id): .overview(spaceID: space, .trip(tripID: id))
        case .record(let space, let id): .transactionEvent(root: .transactions, spaceID: space, eventID: id)
        case .subscription(let space, let id): .subscription(root: .planning, spaceID: space, ownerID: id)
        case .purchaseWait(let space, let id): .purchaseFocus(root: .planning, spaceID: space, focus: .wait(id))
        case .purchaseReview(let space, let id): .purchaseFocus(root: .planning, spaceID: space, focus: .review(id))
        case .shoppingList, .weekendWindow: lifeRoute(of: link, mountedSpaceID: mountedSpaceID)
        }
    }

    private static func lifeRoute(of link: SystemSurfaceLink, mountedSpaceID: UUID) -> ShellRoute? {
        switch link {
        case .shoppingList(let space, let id?):
            .shoppingList(root: .planning, spaceID: space ?? mountedSpaceID, listID: id)
        case .shoppingList(let space, nil): .lifeTools(root: .planning, spaceID: space ?? mountedSpaceID)
        case .weekendWindow(let space, let id): .weekendWindow(root: .planning, spaceID: space, windowID: id)
        default: nil
        }
    }
}

extension SystemSurfaceLink {
    public var spaceID: UUID? {
        switch self {
        case .overview(let space, _): space
        case .planning(let space), .upcoming(let space), .capital(let space), .accounts(let space):
            space
        case .budget(let space, _), .account(let space, _), .goal(let space, _), .trip(let space, _),
            .record(let space, _), .subscription(let space, _), .purchaseWait(let space, _),
            .purchaseReview(let space, _), .weekendWindow(let space, _):
            space
        case .shoppingList(let space, _): space
        case .add(let space): space
        }
    }
}

extension ShellState {
    public func openEntryReview(draftID: UUID) {
        reviewDraftID = draftID
        if sheet == nil { sheet = .add }
    }

    func clearEntryReview() { reviewDraftID = nil }

    public func open(_ link: SystemSurfaceLink, mountedSpaceID: UUID, book: LedgerBook? = nil, at instant: Date) {
        switch SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: mountedSpaceID) {
        case .root(let destination): selection = destination
        case .planningAgenda:
            selection = .planning
            setPath([], for: .planning)
        case .overviewMonth(let month):
            selection = .overview
            setPath([], for: .overview)
            if Self.canShow(month, book: book, at: instant), let date = Self.date(of: month) { selectMonth(date) }
        case .route(let route):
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
        case .budget(let root, _, _), .accountUnit(let root, _, _), .transactionEvent(let root, _, _),
            .goal(let root, _, _):
            root
        default: .overview
        }
    }

    private static func exists(_ link: SystemSurfaceLink, in book: LedgerBook) -> Bool {
        switch link {
        case .record(_, let id): book.events.contains { $0.id.rawValue == id && $0.metadata.state.isActive }
        case .account(_, let id): book.units.contains { $0.id.rawValue == id && $0.metadata.state.isActive }
        case .budget(_, let id):
            book.planning.budgets.contains { $0.budget.id.rawValue == id && $0.budget.metadata.state.isActive }
        case .goal(_, let id): book.planning.goals.contains { $0.id.rawValue == id && $0.metadata.state.isActive }
        default: true
        }
    }

    private static func canShow(_ month: FinancialDate, book: LedgerBook?, at instant: Date) -> Bool {
        guard let now = NativeStoryMonth.financialDay(of: instant, in: .current) else { return false }
        let today = now.year * 12 + now.month
        let dates = (book?.events.map(\.dates.financialDate) ?? []) + (book?.openings.map(\.date) ?? [])
        let months = dates.map { $0.year * 12 + $0.month } + [today]
        return ((months.min() ?? today)...(months.max() ?? today)).contains(month.year * 12 + month.month)
    }

    private static func date(of month: FinancialDate) -> Date? {
        NativeStoryMonth(containing: month).displayDate(in: .current)
    }
}
