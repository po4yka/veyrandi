import Foundation
import Testing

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

    @Test("The clock moves the Overview month only when Overview showed the month of the earlier clock")
    func clockMovesTheFollowedMonth() throws {
        let state = makeShellState()
        let next = try #require(Calendar.current.date(byAdding: .month, value: 1, to: state.now))
        state.setClock(next)
        #expect(state.now == next)
        #expect(state.overviewMonth == next)

        let selected = try #require(Calendar.current.date(byAdding: .month, value: -3, to: next))
        state.overviewMonth = selected
        let later = try #require(Calendar.current.date(byAdding: .month, value: 1, to: next))
        state.setClock(later)
        #expect(state.now == later)
        #expect(state.overviewMonth == selected)
    }
}
