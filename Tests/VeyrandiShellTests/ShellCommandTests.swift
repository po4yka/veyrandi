import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Shell keyboard commands")
@MainActor
struct ShellCommandTests {
    private let space = UUID()
    private let newest = UUID()
    private let chosen = UUID()
    private var calendar: ShellRoute { .calendar(root: .transactions, spaceID: space) }

    private func state() -> ShellState {
        let state = makeShellState()
        state.selection = .transactions
        state.transactions.firstRecord = .init(newest)
        return state
    }

    @Test("Each command runs its action, and every command waits for an open shell sheet")
    func commands() {
        let state = makeShellState()
        state.run(.show(.capital), recordPanes: true)
        #expect(state.selection == .capital)
        state.run(.add, recordPanes: true)
        #expect(state.sheet == .add)

        for command in [ShellCommand.show(.overview), .settings, .search, .add, .back] {
            #expect(!state.canRun(command, recordPanes: true))
        }
        state.run(.show(.overview), recordPanes: true)
        #expect(state.selection == .capital)

        state.sheet = nil
        state.run(.settings, recordPanes: false)
        #expect(state.sheet == .settings)
    }

    @Test("Search opens Transactions over its pages, and a regular width keeps the open record")
    func searchCommand() {
        let state = state()
        state.openRecord(spaceID: space, eventID: chosen)
        state.setRecordPanePath([calendar])
        state.selection = .overview
        state.run(.search, recordPanes: true)
        #expect(state.selection == .transactions)
        #expect(state.transactions.isSearchPresented)
        #expect(state.openRecordID == chosen)
        #expect(state.recordPanePath.isEmpty)

        state.run(.search, recordPanes: false)
        #expect(state.path(for: .transactions).isEmpty)
    }

    @Test("Back closes a page, a pane has nothing to go back from, and an empty stack dims the command")
    func backCommand() {
        let state = state()
        #expect(!state.canRun(.back, recordPanes: true))
        state.openRecord(spaceID: space, eventID: chosen)
        #expect(!state.canRun(.back, recordPanes: true))
        #expect(state.canRun(.back, recordPanes: false))

        state.setRecordPanePath([calendar])
        state.run(.back, recordPanes: true)
        #expect(state.openRecordID == chosen)
        #expect(state.recordPanePath.isEmpty)

        state.run(.back, recordPanes: false)
        #expect(state.path(for: .transactions).isEmpty)
    }

}
