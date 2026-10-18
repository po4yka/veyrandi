import Testing

@testable import VeyrandiUI

@Suite("Sheet dismissal focus requests")
@MainActor
struct ShellSheetFocusReturnTests {
    private let addButton = "shell.toolbar.add"
    private let avatar = "shell.toolbar.avatar"

    private func origin(_ sheet: ShellSheet) -> String { sheet == .add ? addButton : avatar }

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

        #expect(
            state.sheetFocusReturn
                == ShellSheetFocusReturn(destination: .planning, sheet: sheet, route: nil, origin: origin(sheet)))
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
        #expect(request == ShellSheetFocusReturn(destination: .overview, sheet: .add, route: nil, origin: addButton))

        state.selection = .planning
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == request)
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
        #expect(
            state.sheetFocusReturn
                == ShellSheetFocusReturn(destination: .planning, sheet: .settings, route: nil, origin: avatar))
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

        #expect(
            state.sheetFocusReturn
                == ShellSheetFocusReturn(
                    destination: .overview, sheet: .add, route: trip, origin: "native.overview.trip.addRecord"))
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
}
