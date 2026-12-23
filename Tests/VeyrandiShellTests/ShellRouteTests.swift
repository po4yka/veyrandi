import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@MainActor
enum ShellRouteFixtures {
    static let space = UUID()
    static let entity = UUID()

    static func routes() throws -> [(route: ShellRoute, destination: RootDestination)] {
        var all: [(ShellRoute, RootDestination)] = [
            (.analytics(.askAI), .analytics),
            (.analytics(.workDays), .analytics),
            (.analytics(.historyRun(runID: entity)), .analytics),
            (.analytics(.monthStory(year: 2026, month: 9)), .analytics),
            (.calendar(root: .transactions, spaceID: space), .transactions),
            (.upcoming(spaceID: space, day: try FinancialDate(year: 2026, month: 12, day: 17)), .planning),
            (.accountUnit(root: .capital, spaceID: space, unitID: entity), .capital),
            (.transactionEvent(root: .transactions, spaceID: space, eventID: entity), .transactions),
            (.trash(root: .transactions, spaceID: space), .transactions),
            (.trashedRecord(root: .transactions, spaceID: space, groupID: entity), .transactions),
            (.budget(root: .planning, spaceID: space, budgetID: entity), .planning),
            (.budget(root: .overview, spaceID: space, budgetID: entity), .overview),
            (.goal(root: .planning, spaceID: space, goalID: entity), .planning),
            (.budgetDays(root: .planning, spaceID: space, budgetID: entity, periodID: entity), .planning),
            (.budgetDays(root: .overview, spaceID: space, budgetID: entity, periodID: entity), .overview),
            (.subscription(root: .planning, spaceID: space, ownerID: entity), .planning),
            (.subscriptionCosts(root: .planning, spaceID: space), .planning),
            (.subscriptionCosts(root: .overview, spaceID: space), .overview),
            (.promisedTime(root: .planning, spaceID: space), .planning),
            (.purchaseDecisions(root: .planning, spaceID: space), .planning),
            (.subscriptionReview(root: .planning, spaceID: space), .planning),
            (.subscriptions(root: .planning, spaceID: space), .planning),
            (.planningOverview(spaceID: space, .trips), .planning),
            (.debt(root: .capital, spaceID: space, debtID: entity), .capital),
            (.debt(root: .overview, spaceID: space, debtID: entity), .overview),
            (.investment(root: .capital, spaceID: space, positionID: entity), .capital),
            (.capitalSnapshots(spaceID: space), .capital),
            (.lifeTools(root: .planning, spaceID: space), .planning),
            (.lifeTools(root: .capital, spaceID: space), .capital),
            (.shoppingList(root: .planning, spaceID: space, listID: entity), .planning),
            (.weekendWindow(root: .planning, spaceID: space, windowID: entity), .planning),
            (.plans(root: .planning, spaceID: space), .planning),
            (.plan(root: .planning, spaceID: space, planID: entity), .planning),
        ]
        all += try overviewRoutes().map { (.overview(spaceID: space, $0), .overview) }
        return all.map { (route: $0.0, destination: $0.1) }
    }

    static func overviewRoutes() throws -> [OverviewRoute] {
        let day = try FinancialDate(year: 2026, month: 10, day: 17)
        return [
            .cashFlowDetail, .flowList, .days(.month), .days(.week), .dayRecords(day), .periodRecords,
            .flowRecords(.income), .flowRecords(.expense),
            .categoryRecords(.init(categoryID: entity, isOther: false, scope: .month)),
            .categoryRecords(.init(categoryID: nil, isOther: true, scope: .week)),
            .categories(.month), .categories(.week), .upcoming, .capitalHistory, .capitalSnapshot(day),
            .positions(liabilities: false), .positions(liabilities: true), .unavailableValues, .monthChange, .trips,
            .monthChangeRecords(categoryID: entity), .monthChangeRecords(categoryID: nil),
            .trip(tripID: entity), .workInsight, .emptyOwner(.goals),
        ]
    }
}

@Suite("Shell routes")
@MainActor
struct ShellRouteTests {
    @Test("Every route belongs to the destination that it carries")
    func destinations() throws {
        for fixture in try ShellRouteFixtures.routes() {
            #expect(fixture.route.destination == fixture.destination, "\(fixture.route)")
        }
    }

    @Test("Every route survives a Codable round trip")
    func codableRoundTrip() throws {
        let routes = try ShellRouteFixtures.routes().map(\.route)
        let data = try JSONEncoder().encode(routes)
        #expect(try JSONDecoder().decode([ShellRoute].self, from: data) == routes)
    }

    @Test("Opening a route selects its destination and pushes it once")
    func openSelectsAndPushesOnce() throws {
        for fixture in try ShellRouteFixtures.routes() {
            let state = makeShellState()
            state.open(fixture.route)
            state.open(fixture.route)
            #expect(state.selection == fixture.destination, "\(fixture.route)")
            #expect(state.path(for: fixture.destination) == [fixture.route], "\(fixture.route)")
            for other in RootDestination.allCases where other != fixture.destination {
                #expect(state.path(for: other).isEmpty, "\(fixture.route) leaked into \(other)")
            }
        }
    }

    @Test("A stack keeps only the routes of its destination")
    func setPathFiltersByDestination() throws {
        let state = makeShellState()
        let all = try ShellRouteFixtures.routes().map(\.route)
        for destination in RootDestination.allCases {
            state.setPath(all, for: destination)
            #expect(state.path(for: destination) == all.filter { $0.destination == destination })
        }
    }

    @Test("A page reached from another root stays in the root that opened it")
    func routeFromAnotherRootStaysThere() {
        let state = makeShellState()
        let fromOverview = ShellRoute.debt(
            root: .overview, spaceID: ShellRouteFixtures.space, debtID: ShellRouteFixtures.entity)
        state.open(fromOverview)
        #expect(state.selection == .overview)
        #expect(state.path(for: .overview) == [fromOverview])
        #expect(state.path(for: .capital).isEmpty)
    }
}
