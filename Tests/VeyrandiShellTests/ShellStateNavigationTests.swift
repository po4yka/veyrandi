import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Shell navigation state")
@MainActor
struct ShellStateNavigationTests {
    private let askAI = ShellRoute.analytics(.askAI)

    @Test("A new state starts on Overview with no stack, no sheet, and amounts shown")
    func initialState() {
        let state = makeShellState()
        #expect(state.selection == .overview)
        #expect(RootDestination.allCases.allSatisfy { state.path(for: $0).isEmpty })
        #expect(state.sheet == nil)
        #expect(state.amountsHidden == false)
    }

    @Test("A route in Analytics survives selecting Planning and Analytics, and Planning stays empty")
    func routeSurvivesTabChanges() {
        let state = makeShellState()
        state.selection = .analytics
        state.setPath([askAI], for: .analytics)

        state.selection = .planning
        #expect(state.path(for: .planning).isEmpty)
        #expect(state.path(for: .analytics) == [askAI])

        state.selection = .analytics
        #expect(state.path(for: .analytics) == [askAI])
        #expect(state.path(for: .planning).isEmpty)
    }

    @Test("Opening a route from Overview selects Analytics and pushes the route once")
    func openFromAnotherDestination() {
        let state = makeShellState()
        #expect(state.selection == .overview)

        state.open(askAI)

        #expect(state.selection == .analytics)
        #expect(state.path(for: .analytics) == [askAI])
        for destination in RootDestination.allCases where destination != .analytics {
            #expect(state.path(for: destination).isEmpty)
        }
    }

    @Test("Opening the same route twice keeps it once")
    func openTwiceKeepsOneRoute() {
        let state = makeShellState()
        state.open(askAI)
        state.open(askAI)
        #expect(state.path(for: .analytics) == [askAI])
    }

    @Test("Setting a stack replaces that stack only")
    func setPathReplacesOneStack() {
        let state = makeShellState()
        state.open(askAI)

        state.setPath([], for: .analytics)
        #expect(state.path(for: .analytics).isEmpty)

        state.setPath([askAI], for: .analytics)
        #expect(state.path(for: .analytics) == [askAI])
        #expect(RootDestination.allCases.filter { $0 != .analytics }.allSatisfy { state.path(for: $0).isEmpty })
    }

    @Test("A stack that holds the Ask AI route is kept for Analytics and dropped for Planning")
    func setPathKeepsOnlyOwnRoutes() {
        let state = makeShellState()
        state.open(askAI)

        state.setPath([askAI], for: .planning)

        #expect(state.path(for: .planning).isEmpty)
        #expect(state.path(for: .analytics) == [askAI])
    }

    @Test("The Ask AI route belongs to Analytics")
    func routeDestination() {
        #expect(askAI.destination == .analytics)
    }

    @Test("Routes and stacks survive a Codable round trip")
    func codableRoundTrip() throws {
        let routes = [askAI]
        let stacks: [RootDestination: [ShellRoute]] = [.analytics: routes, .planning: []]
        let decoder = JSONDecoder()
        let encoder = JSONEncoder()
        #expect(try decoder.decode([ShellRoute].self, from: encoder.encode(routes)) == routes)
        let decoded = try decoder.decode([RootDestination: [ShellRoute]].self, from: encoder.encode(stacks))
        #expect(decoded == stacks)
    }

    @Test("The clock moves the chosen month only when the roots showed the month of the earlier clock")
    func clockMovesTheFollowedMonth() throws {
        let state = makeShellState()
        let next = try #require(Calendar.current.date(byAdding: .month, value: 1, to: state.now))
        state.setClock(next)
        #expect(state.now == next)
        #expect(state.month(reference: nil) == next)

        state.selectMonth(next)
        let following = try #require(Calendar.current.date(byAdding: .month, value: 1, to: next))
        state.setClock(following)
        #expect(state.month(reference: nil) == following)

        let selected = try #require(Calendar.current.date(byAdding: .month, value: -3, to: following))
        state.selectMonth(selected)
        let later = try #require(Calendar.current.date(byAdding: .month, value: 1, to: following))
        state.setClock(later)
        #expect(state.now == later)
        #expect(state.month(reference: nil) == selected)
    }

    @Test("A month chosen on one root is the month of every root and clears a day of Transactions")
    func oneChosenMonth() throws {
        let state = makeShellState()
        state.transactions.query.day = try FinancialDate(year: 2026, month: 12, day: 3)
        state.transactions.query.text = "rent"
        let november = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 1)))
        state.selectMonth(november)
        for destination in RootDestination.allCases {
            state.selection = destination
            #expect(state.month(reference: nil) == november)
        }
        #expect(state.transactions.query.day == nil)
        #expect(state.transactions.query.text == "rent")
    }

    @Test("With no chosen month the roots show the month of the example reference day")
    func referenceMonth() throws {
        let state = makeShellState()
        let reference = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 24)))
        #expect(state.month(reference: reference) == reference)
        let july = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 7, day: 1)))
        state.selectMonth(july)
        #expect(state.month(reference: reference) == july)
        state.followCurrentMonth()
        #expect(state.month(reference: reference) == reference)
    }
}
