import Observation
import Testing

@testable import VeyrandiUI

@Suite("Shell sheet and Hide amounts state")
@MainActor
struct ShellStateSheetTests {
    @Test("Presenting a sheet sets it, and a second sheet replaces the first", arguments: [ShellSheet.add, .settings])
    func presentSetsTheSheet(sheet: ShellSheet) {
        let state = makeShellState()
        state.present(sheet, from: "shell.toolbar.add")
        #expect(state.sheet == sheet)

        let other: ShellSheet = sheet == .add ? .settings : .add
        state.present(other, from: "shell.toolbar.avatar")
        #expect(state.sheet == other)
    }

    @Test("Closing a sheet keeps the selection and every stack")
    func closingKeepsNavigation() {
        let state = makeShellState()
        state.open(.analytics(.askAI))
        state.selection = .planning
        state.present(.add, from: "shell.toolbar.add")
        #expect(state.sheet == .add)

        state.sheet = nil

        #expect(state.sheet == nil)
        #expect(state.selection == .planning)
        #expect(state.path(for: .analytics) == [.analytics(.askAI)])
        #expect(state.path(for: .planning).isEmpty)
    }

    @Test("Hiding amounts twice keeps them hidden, and showing them then shows amounts")
    func setAmountsHiddenIsIdempotent() {
        let state = makeShellState()

        state.setAmountsHidden(true)
        state.setAmountsHidden(true)
        #expect(state.amountsHidden)

        state.setAmountsHidden(false)
        #expect(state.amountsHidden == false)
    }

    @Test("Toggling flips the flag each time and changes no navigation")
    func toggleFlipsTheFlag() {
        let state = makeShellState()
        state.open(.analytics(.askAI))
        state.present(.settings, from: "shell.toolbar.avatar")

        state.toggleAmounts()
        #expect(state.amountsHidden)
        state.toggleAmounts()
        #expect(state.amountsHidden == false)

        #expect(state.selection == .analytics)
        #expect(state.path(for: .analytics) == [.analytics(.askAI)])
        #expect(state.sheet == .settings)
    }

    @Test("A reader that reads the unit again during the change gets the new unit")
    func unitReachesAReaderThatReadsDuringTheChange() {
        let state = makeShellState()
        let reader = UnitReader(state: state)
        reader.read()
        #expect(reader.shown == false)

        state.lifeTimeUnit = true
        #expect(reader.shown == true)

        state.lifeTimeUnit = false
        #expect(reader.shown == false)
    }

    @Test("Each sheet has its own identifier", arguments: [(ShellSheet.add, "add"), (.settings, "settings")])
    func sheetIdentifier(sheet: ShellSheet, expected: String) {
        #expect(sheet.id == expected)
    }
}

@MainActor
private final class UnitReader {
    private let state: ShellState
    private(set) var shown: Bool?

    init(state: ShellState) { self.state = state }

    func read() {
        shown = withObservationTracking {
            state.lifeTimeUnit
        } onChange: {
            MainActor.assumeIsolated { self.read() }
        }
    }
}
