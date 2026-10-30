import Testing

@testable import VeyrandiUI

@Suite("Sheet dismissal focus requests")
@MainActor
struct ShellSheetFocusReturnTests {
    private let addButton = "shell.toolbar.add"
    private let avatar = "shell.toolbar.avatar"

    private func origin(_ sheet: ShellSheet) -> String { sheet == .add ? addButton : avatar }

    private func expectRequest(
        _ request: ShellSheetFocusReturn?, destination: RootDestination, sheet: ShellSheet,
        route: ShellRoute? = nil, origin: String
    ) {
        #expect(request != nil)
        #expect(request?.destination == destination)
        #expect(request?.sheet == sheet)
        #expect(request?.route == route)
        #expect(request?.origin == origin)
    }

    @Test(
        "Dismissal callback targets the presenting control and keeps navigation",
        arguments: [ShellSheet.add, .settings])
    func dismissalRequestsPresentingControl(sheet: ShellSheet) {
        let state = makeShellState()
        state.open(.analytics(.askAI))
        state.selection = .planning
        state.present(sheet, from: origin(sheet))
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        #expect(state.sheetFocusReturn == nil)

        state.sheetDidDismiss()

        expectRequest(state.sheetFocusReturn, destination: .planning, sheet: sheet, origin: origin(sheet))
        #expect(state.selection == .planning)
        #expect(state.path(for: .analytics) == [.analytics(.askAI)])
        #expect(state.path(for: .planning).isEmpty)
    }

    @Test("An early callback keeps the pending origin", arguments: [ShellSheet.add, .settings])
    func stillOpenCallbackPreservesPendingOrigin(sheet: ShellSheet) {
        let state = makeShellState()
        state.selection = .capital
        state.present(sheet, from: origin(sheet))

        state.sheetDidDismiss()

        #expect(state.sheet == sheet)
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn?.destination == .capital)
        #expect(state.sheetFocusReturn?.origin == origin(sheet))
    }

    @Test("Callbacks without presentation and repeated callbacks create no new target")
    func missingAndRepeatedCallbacksDoNotChangeTheRequest() {
        let state = makeShellState()
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)

        state.present(.add, from: addButton)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = state.sheetFocusReturn
        expectRequest(request, destination: .overview, sheet: .add, origin: addButton)
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == request)

        state.selection = .planning
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)
        #expect(state.selection == .planning)
    }

    @Test("A replacement sheet retains its own origin until it closes")
    func replacementTargetsTheLatestPresentation() {
        let state = makeShellState()
        state.present(.add, from: addButton)
        state.selection = .planning
        state.present(.settings, from: avatar)

        state.sheetDidDismiss()

        #expect(state.sheet == .settings)
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        state.sheetDidDismiss()
        expectRequest(state.sheetFocusReturn, destination: .planning, sheet: .settings, origin: avatar)
    }

    @Test(
        "Presenting the same sheet again clears the old request and records a fresh origin",
        arguments: [ShellSheet.add, .settings])
    func repeatedPresentationHasAFreshTarget(sheet: ShellSheet) {
        let state = makeShellState()
        state.present(sheet, from: origin(sheet))
        state.sheet = nil
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn?.destination == .overview)

        state.selection = .capital
        state.present(sheet, from: origin(sheet))
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        #expect(state.sheetFocusReturn == nil)
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn?.destination == .capital)
    }

    @Test(
        "A changed destination discards the origin instead of reviving it later",
        arguments: [ShellSheet.add, .settings])
    func changedSelectionCannotResurrectTheOrigin(sheet: ShellSheet) {
        let state = makeShellState()
        state.present(sheet, from: origin(sheet))
        state.selection = .planning
        state.sheet = nil

        state.sheetDidDismiss()

        #expect(state.sheetFocusReturn == nil)
        state.selection = .overview
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)
    }

    @Test(
        "A page above the origin discards the request even after returning to the root",
        arguments: [ShellSheet.add, .settings])
    func pushedOriginCannotResurrectTheRequest(sheet: ShellSheet) {
        let state = makeShellState()
        state.selection = .analytics
        state.present(sheet, from: origin(sheet))
        state.open(.analytics(.askAI))
        state.sheet = nil

        state.sheetDidDismiss()

        #expect(state.sheetFocusReturn == nil)
        #expect(state.path(for: .analytics) == [.analytics(.askAI)])
        state.setPath([], for: .analytics)
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)
    }

    @Test("A sheet presented from a pushed page returns focus to that page's control")
    func pushedPagePresenterReceivesTheRequest() {
        let state = makeShellState()
        let trip = ShellRoute.overview(spaceID: ShellRouteFixtures.space, .trip(tripID: ShellRouteFixtures.entity))
        state.open(trip)
        state.present(.add, from: "native.overview.trip.addRecord")
        state.sheet = nil

        state.sheetDidDismiss()

        expectRequest(
            state.sheetFocusReturn, destination: .overview, sheet: .add, route: trip,
            origin: "native.overview.trip.addRecord")
    }

    @Test("A page popped before the sheet closes makes no request")
    func poppedPresenterMakesNoRequest() {
        let state = makeShellState()
        let trip = ShellRoute.overview(spaceID: ShellRouteFixtures.space, .trip(tripID: ShellRouteFixtures.entity))
        state.open(trip)
        state.present(.add, from: "native.overview.trip.addRecord")
        state.setPath([], for: .overview)
        state.sheet = nil

        state.sheetDidDismiss()

        #expect(state.sheetFocusReturn == nil)
    }

    @Test("A valid delivery is claimed once", arguments: [ShellSheet.add, .settings])
    func requestIsClaimedOnce(sheet: ShellSheet) throws {
        let state = makeShellState()
        state.present(sheet, from: origin(sheet))
        state.sheet = nil
        state.sheetDidDismiss()
        let request = try #require(state.sheetFocusReturn)
        #expect(state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: origin(sheet)))
        #expect(state.sheetFocusReturn == nil)
        #expect(!state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: origin(sheet)))
        #expect(state.selection == .overview)
        #expect(state.path(for: .overview).isEmpty)
        #expect(state.sheet == nil)
    }

    @Test("An unrelated origin, destination or route cannot consume the delivery")
    func wrongControlCannotClaim() throws {
        let state = makeShellState()
        state.present(.add, from: addButton)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = try #require(state.sheetFocusReturn)
        let trip = ShellRoute.overview(spaceID: ShellRouteFixtures.space, .trip(tripID: ShellRouteFixtures.entity))
        #expect(!state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: avatar))
        #expect(state.sheetFocusReturn == request)
        #expect(!state.claimSheetFocusReturn(request, destination: .planning, route: nil, origin: addButton))
        #expect(state.sheetFocusReturn == request)
        #expect(!state.claimSheetFocusReturn(request, destination: .overview, route: trip, origin: addButton))
        #expect(state.sheetFocusReturn == request)
        #expect(state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: addButton))
    }

    @Test("An old callback cannot claim a repeated identical presentation", arguments: [ShellSheet.add, .settings])
    func repeatedIdenticalPresentationHasDistinctDelivery(sheet: ShellSheet) throws {
        let state = makeShellState()
        state.present(sheet, from: origin(sheet))
        state.sheet = nil
        state.sheetDidDismiss()
        let old = try #require(state.sheetFocusReturn)
        state.present(sheet, from: origin(sheet))
        #expect(state.sheetFocusReturn == nil)
        #expect(!state.claimSheetFocusReturn(old, destination: .overview, route: nil, origin: origin(sheet)))
        state.sheet = nil
        state.sheetDidDismiss()
        let fresh = try #require(state.sheetFocusReturn)
        #expect(old.id != fresh.id)
        #expect(old != fresh)
        #expect(!state.claimSheetFocusReturn(old, destination: .overview, route: nil, origin: origin(sheet)))
        #expect(state.sheetFocusReturn == fresh)
        #expect(state.claimSheetFocusReturn(fresh, destination: .overview, route: nil, origin: origin(sheet)))
        #expect(state.sheetFocusReturn == nil)
    }

    @Test("Returning to a destination does not revive a delivered request")
    func selectionNavigationInvalidatesDelivery() throws {
        let state = makeShellState()
        state.present(.add, from: addButton)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = try #require(state.sheetFocusReturn)
        state.selection = .planning
        #expect(state.sheetFocusReturn == nil)
        state.selection = .overview
        #expect(!state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: addButton))
    }

    @Test("Pushing and popping the origin path does not revive a delivered request")
    func pathNavigationInvalidatesDelivery() throws {
        let state = makeShellState()
        state.present(.add, from: addButton)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = try #require(state.sheetFocusReturn)
        let trip = ShellRoute.overview(spaceID: ShellRouteFixtures.space, .trip(tripID: ShellRouteFixtures.entity))
        state.open(trip)
        #expect(state.sheetFocusReturn == nil)
        state.setPath([], for: .overview)
        #expect(!state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: addButton))
    }

    @Test("Unchanged and unrelated paths keep a valid delivery")
    func unrelatedNavigationKeepsDelivery() throws {
        let state = makeShellState()
        state.open(.analytics(.askAI))
        state.present(.settings, from: avatar)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = try #require(state.sheetFocusReturn)
        state.open(.analytics(.askAI))
        state.setPath([.analytics(.askAI)], for: .analytics)
        state.setPath([], for: .overview)
        #expect(state.sheetFocusReturn == request)
        #expect(
            state.claimSheetFocusReturn(request, destination: .analytics, route: .analytics(.askAI), origin: avatar))
    }

    @Test("A direct new presentation invalidates an earlier published delivery")
    func presentationInvalidatesDelivery() throws {
        let state = makeShellState()
        state.present(.add, from: addButton)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = try #require(state.sheetFocusReturn)
        state.sheet = .settings
        #expect(state.sheetFocusReturn == nil)
        #expect(!state.claimSheetFocusReturn(request, destination: .overview, route: nil, origin: addButton))
        state.sheet = nil
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)
    }

}
