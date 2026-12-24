public import Foundation
public import VeyrandiCore

public enum AnalyticsRoute: Hashable, Codable, Sendable {
    case askAI
    case historyRun(runID: UUID)
    case monthStory(year: Int, month: Int)
    case overview(spaceID: UUID, OverviewRoute)
    case cashFlow
    case categories
    case workDays
    case weekOverWeek
    case comparisonCategory(categoryID: UUID?)
    case categoryRecords(categoryID: UUID?, filtered: Bool)
    case periodRecords(start: FinancialDate, end: FinancialDate)
    case purchasePatterns
    case places
    case placesNotOnMap
    case placesRecords(PlacesRecordSource)
}

public enum PurchaseFocus: Hashable, Codable, Sendable {
    case wait(UUID)
    case review(UUID)
}

public enum PlacesRecordSource: Hashable, Codable, Sendable {
    case place(UUID)
    case noPlace, noMapPosition
}

public enum ShellRoute: Hashable, Codable, Sendable {
    case analytics(AnalyticsRoute)
    case accountUnit(root: RootDestination, spaceID: UUID, unitID: UUID)
    case transactionEvent(root: RootDestination, spaceID: UUID, eventID: UUID)

    case calendar(root: RootDestination, spaceID: UUID)
    case upcoming(spaceID: UUID, day: FinancialDate?, weekStart: FinancialDate? = nil)
    case trash(root: RootDestination, spaceID: UUID)
    case trashedRecord(root: RootDestination, spaceID: UUID, groupID: UUID)

    case budget(root: RootDestination, spaceID: UUID, budgetID: UUID)
    case budgetDays(root: RootDestination, spaceID: UUID, budgetID: UUID, periodID: UUID)
    case goal(root: RootDestination, spaceID: UUID, goalID: UUID)
    case subscription(root: RootDestination, spaceID: UUID, ownerID: UUID)
    case subscriptionCosts(root: RootDestination, spaceID: UUID)
    case promisedTime(root: RootDestination, spaceID: UUID)
    case purchaseDecisions(root: RootDestination, spaceID: UUID)
    case purchaseFocus(root: RootDestination, spaceID: UUID, focus: PurchaseFocus)
    case subscriptionReview(root: RootDestination, spaceID: UUID)
    case subscriptions(root: RootDestination, spaceID: UUID)
    case debt(root: RootDestination, spaceID: UUID, debtID: UUID)
    case investment(root: RootDestination, spaceID: UUID, positionID: UUID)
    case noncash(root: RootDestination, spaceID: UUID, positionID: UUID)
    case portfolio(root: RootDestination, spaceID: UUID)
    case capitalSnapshots(spaceID: UUID)
    case lifeTools(root: RootDestination, spaceID: UUID)
    case shoppingList(root: RootDestination, spaceID: UUID, listID: UUID)
    case weekendWindow(root: RootDestination, spaceID: UUID, windowID: UUID)
    case job(root: RootDestination, spaceID: UUID, jobID: UUID)
    case habit(root: RootDestination, spaceID: UUID, habitID: UUID)
    case ownedItem(root: RootDestination, spaceID: UUID, itemID: UUID)
    case plans(root: RootDestination, spaceID: UUID)
    case plan(root: RootDestination, spaceID: UUID, planID: UUID)
    case overview(spaceID: UUID, OverviewRoute)
    case planningOverview(spaceID: UUID, OverviewRoute)

    public var destination: RootDestination {
        switch self {
        case .analytics: .analytics
        case .overview: .overview
        case .planningOverview, .upcoming: .planning
        case .capitalSnapshots: .capital
        case let .accountUnit(root, _, _): root
        case let .transactionEvent(root, _, _): root
        case let .calendar(root, _): root
        case let .trash(root, _): root
        case let .trashedRecord(root, _, _): root
        case let .budget(root, _, _): root
        case let .budgetDays(root, _, _, _): root
        case let .goal(root, _, _): root
        case let .subscription(root, _, _): root
        case let .subscriptionCosts(root, _): root
        case let .promisedTime(root, _): root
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
