public import Foundation
public import VeyrandiCore

/// A page that the Analytics stack can show.
public enum AnalyticsRoute: Hashable, Codable, Sendable {
    case askAI
    case historyRun(runID: UUID)
    /// The story page of one calendar month.
    case monthStory(year: Int, month: Int)
    /// An Overview page that draws the chosen Analytics scope and stays in the Analytics stack.
    case overview(spaceID: UUID, OverviewRoute)
    /// The Cash flow report with the Over time and Flow component of Overview.
    case cashFlow
    /// The Categories report with its filters.
    case categories
    /// Week over week. Compare periods in the More menu opens the same page.
    case weekOverWeek
    /// The records behind one category row of the comparison. An uncategorized row has no identifier.
    case comparisonCategory(categoryID: UUID?)
    case categoryRecords(categoryID: UUID?, filtered: Bool)
    /// The records of one By week or By day row of the Cash flow report.
    case periodRecords(start: FinancialDate, end: FinancialDate)
    case purchasePatterns
    /// The Places report of the chosen Analytics scope.
    case places
    case placesNotOnMap
    case placesRecords(PlacesRecordSource)
}

/// The records that a Places page opens.
/// What a purchase reminder opens: the decide sheet of a wait, or the review of a purchase record.
public enum PurchaseFocus: Hashable, Codable, Sendable {
    case wait(UUID)
    case review(UUID)
}

public enum PlacesRecordSource: Hashable, Codable, Sendable {
    case place(UUID)
    case noPlace, noMapPosition
}

/// A page that a destination stack can show. A route holds stable identifiers only, never a copied record. A page
/// that several roots can reach carries the root whose stack holds it.
public enum ShellRoute: Hashable, Codable, Sendable {
    case analytics(AnalyticsRoute)
    case accountUnit(root: RootDestination, spaceID: UUID, unitID: UUID)
    case transactionEvent(root: RootDestination, spaceID: UUID, eventID: UUID)

    /// The month calendar with the records of each day.
    case calendar(root: RootDestination, spaceID: UUID)
    case trash(root: RootDestination, spaceID: UUID)
    case trashedRecord(root: RootDestination, spaceID: UUID, groupID: UUID)

    case accounts(root: RootDestination, spaceID: UUID)
    case budget(root: RootDestination, spaceID: UUID, budgetID: UUID)
    /// The days of the Cumulative spending chart of one period of a budget, as a list.
    case budgetDays(root: RootDestination, spaceID: UUID, budgetID: UUID, periodID: UUID)
    case goal(root: RootDestination, spaceID: UUID, goalID: UUID)
    case subscription(root: RootDestination, spaceID: UUID, ownerID: UUID)
    /// The Subscription costs page: the planned charges of the next 12 months.
    case subscriptionCosts(root: RootDestination, spaceID: UUID)
    /// Purchase decisions: the waiting list, reviews, Wallet payments, commitments, and challenges.
    case purchaseDecisions(root: RootDestination, spaceID: UUID)
    /// Purchase decisions with the sheet of one wait or one purchase review open, from a reminder.
    case purchaseFocus(root: RootDestination, spaceID: UUID, focus: PurchaseFocus)
    /// Review subscriptions: decisions, this month's charges, usage, overlaps, and paying accounts.
    case subscriptionReview(root: RootDestination, spaceID: UUID)
    /// Every subscription of the space by state: Active, Paused and ending, Ended, and Archived, with search.
    case subscriptions(root: RootDestination, spaceID: UUID)
    case debt(root: RootDestination, spaceID: UUID, debtID: UUID)
    case investment(root: RootDestination, spaceID: UUID, positionID: UUID)
    case noncash(root: RootDestination, spaceID: UUID, positionID: UUID)
    case portfolio(root: RootDestination, spaceID: UUID)
    /// Life tools: shopping lists, weekend windows, jobs, habits, and owned items.
    case lifeTools(root: RootDestination, spaceID: UUID)
    case shoppingList(root: RootDestination, spaceID: UUID, listID: UUID)
    case weekendWindow(root: RootDestination, spaceID: UUID, windowID: UUID)
    case job(root: RootDestination, spaceID: UUID, jobID: UUID)
    case habit(root: RootDestination, spaceID: UUID, habitID: UUID)
    case ownedItem(root: RootDestination, spaceID: UUID, itemID: UUID)
    /// Plans with the All, Purchases, and Expenses views.
    case plans(root: RootDestination, spaceID: UUID)
    case plan(root: RootDestination, spaceID: UUID, planID: UUID)
    case overview(spaceID: UUID, OverviewRoute)
    /// An Overview page that Planning reuses, such as Trips and events. It stays in the Planning stack.
    case planningOverview(spaceID: UUID, OverviewRoute)

    /// The destination whose stack holds the route.
    public var destination: RootDestination {
        switch self {
        case .analytics: .analytics
        case .overview: .overview
        case .planningOverview: .planning
        case let .accountUnit(root, _, _): root
        case let .transactionEvent(root, _, _): root
        case let .calendar(root, _): root
        case let .trash(root, _): root
        case let .trashedRecord(root, _, _): root
        case let .accounts(root, _): root
        case let .budget(root, _, _): root
        case let .budgetDays(root, _, _, _): root
        case let .goal(root, _, _): root
        case let .subscription(root, _, _): root
        case let .subscriptionCosts(root, _): root
        case let .purchaseDecisions(root, _): root
        case let .purchaseFocus(root, _, _): root
        case let .subscriptionReview(root, _): root
        case let .subscriptions(root, _): root
        case let .debt(root, _, _): root
        case let .investment(root, _, _): root
        case let .noncash(root, _, _): root
        case let .portfolio(root, _): root
        case let .lifeTools(root, _): root
        case let .shoppingList(root, _, _): root
        case let .weekendWindow(root, _, _): root
        case let .job(root, _, _): root
        case let .habit(root, _, _): root
        case let .ownedItem(root, _, _): root
        case let .plans(root, _): root
        case let .plan(root, _, _): root
        }
    }
}
