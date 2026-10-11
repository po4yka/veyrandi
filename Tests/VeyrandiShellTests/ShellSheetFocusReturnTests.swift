import Testing

@testable import VeyrandiUI

@Suite("Sheet dismissal focus requests")
@MainActor
struct ShellSheetFocusReturnTests {
    @Test(
        "Dismissal callback targets the presenting root and keeps navigation", arguments: [ShellSheet.add, .settings])
    func dismissalRequestsPresentingControl(sheet: ShellSheet) {
        let state = makeShellState()
        state.open(.analytics(.askAI))
        state.selection = .planning
        state.present(sheet)
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        #expect(state.sheetFocusReturn == nil)

        state.sheetDidDismiss()

        #expect(state.sheetFocusReturn == ShellSheetFocusReturn(destination: .planning, sheet: sheet))
        #expect(state.selection == .planning)
        #expect(state.path(for: .analytics) == [.analytics(.askAI)])
        #expect(state.path(for: .planning).isEmpty)
    }

    @Test("An early callback keeps the pending origin", arguments: [ShellSheet.add, .settings])
    func stillOpenCallbackPreservesPendingOrigin(sheet: ShellSheet) {
        let state = makeShellState()
        state.selection = .capital
        state.present(sheet)

        state.sheetDidDismiss()

        #expect(state.sheet == sheet)
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == ShellSheetFocusReturn(destination: .capital, sheet: sheet))
    }

    @Test("Callbacks without presentation and repeated callbacks create no new target")
    func missingAndRepeatedCallbacksDoNotChangeTheRequest() {
        let state = makeShellState()
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)

        state.present(.add)
        state.sheet = nil
        state.sheetDidDismiss()
        let request = state.sheetFocusReturn
        #expect(request == ShellSheetFocusReturn(destination: .overview, sheet: .add))

        state.selection = .planning
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == request)
        #expect(state.selection == .planning)
    }

    @Test("A replacement sheet retains its own origin until it closes")
    func replacementTargetsTheLatestPresentation() {
        let state = makeShellState()
        state.present(.add)
        state.selection = .planning
        state.present(.settings)

        state.sheetDidDismiss()

        #expect(state.sheet == .settings)
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == ShellSheetFocusReturn(destination: .planning, sheet: .settings))
    }

    @Test(
        "Presenting the same sheet again clears the old request and records a fresh origin",
        arguments: [ShellSheet.add, .settings])
    func repeatedPresentationHasAFreshTarget(sheet: ShellSheet) {
        let state = makeShellState()
        state.present(sheet)
        state.sheet = nil
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == ShellSheetFocusReturn(destination: .overview, sheet: sheet))

        state.selection = .capital
        state.present(sheet)
        #expect(state.sheetFocusReturn == nil)
        state.sheet = nil
        #expect(state.sheetFocusReturn == nil)
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == ShellSheetFocusReturn(destination: .capital, sheet: sheet))
    }

    @Test(
        "A changed destination discards the origin instead of reviving it later",
        arguments: [ShellSheet.add, .settings])
    func changedSelectionCannotResurrectTheOrigin(sheet: ShellSheet) {
        let state = makeShellState()
        state.present(sheet)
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
        state.present(sheet)
        state.open(.analytics(.askAI))
        state.sheet = nil

        state.sheetDidDismiss()

        #expect(state.sheetFocusReturn == nil)
        #expect(state.path(for: .analytics) == [.analytics(.askAI)])
        state.setPath([], for: .analytics)
        state.sheetDidDismiss()
        #expect(state.sheetFocusReturn == nil)
    }
}
