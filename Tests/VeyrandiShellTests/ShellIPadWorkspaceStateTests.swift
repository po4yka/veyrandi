import Foundation
import SwiftUI
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("iPad record panes")
@MainActor
struct ShellIPadWorkspaceStateTests {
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

    @Test("The pane opens on the newest record without storing a choice, so a compact stack stays empty")
    func defaultRecord() {
        let state = state()
        #expect(state.recordPane(spaceID: space) == .record(spaceID: space, eventID: newest))
        #expect(state.path(for: .transactions).isEmpty)
    }

    @Test("A list with no record, and Select mode, ask for a record")
    func noRecord() {
        let state = state()
        state.transactions.selecting = true
        #expect(state.recordPane(spaceID: space) == .noRecord)
        state.transactions.selecting = false
        state.transactions.firstRecord = nil
        #expect(state.recordPane(spaceID: space) == .noRecord)
    }

    @Test("The panes need a regular width and a text size below the accessibility sizes")
    func panesShown() {
        #expect(TransactionsRecordPane.shown(widthClass: .regular, textSize: .xxxLarge))
        #expect(!TransactionsRecordPane.shown(widthClass: .regular, textSize: .accessibility1))
        #expect(!TransactionsRecordPane.shown(widthClass: .compact, textSize: .large))
        #expect(!TransactionsRecordPane.shown(widthClass: nil, textSize: .large))
    }

    @Test("An opened record is the first route, so a width change keeps it, and Select mode keeps it open")
    func openedRecord() {
        let state = state()
        state.openRecord(spaceID: space, eventID: chosen)
        #expect(state.path(for: .transactions).count == 1)
        #expect(state.recordPanePath.isEmpty)
        #expect(state.recordPane(spaceID: space) == .record(spaceID: space, eventID: chosen))
        state.transactions.selecting = true
        #expect(state.shownRecordID == chosen)
    }

    @Test("Hidden mode shows no record and keeps the choice for when amounts return")
    func hiddenMode() {
        let state = state()
        state.setAmountsHidden(true)
        #expect(state.recordPane(spaceID: space) == .amountsHidden)
        #expect(state.shownRecordID == nil)
        state.openRecord(spaceID: space, eventID: chosen)
        #expect(state.recordPane(spaceID: space) == .amountsHidden)
        state.setAmountsHidden(false)
        #expect(state.recordPane(spaceID: space) == .record(spaceID: space, eventID: chosen))
    }

    @Test("Pages above the record stay in the pane stack, and a new row closes them")
    func panePages() {
        let state = state()
        state.setRecordPanePath([calendar])
        #expect(state.path(for: .transactions) == [calendar])
        #expect(state.recordPane(spaceID: space) == .record(spaceID: space, eventID: newest))

        state.openRecord(spaceID: space, eventID: chosen)
        state.setRecordPanePath([calendar])
        #expect(state.path(for: .transactions).count == 2)
        #expect(state.recordPanePath == [calendar])
        #expect(state.openRecordID == chosen)

        state.openRecord(spaceID: space, eventID: newest)
        #expect(state.recordPanePath.isEmpty)
        #expect(state.openRecordID == newest)
    }

    @Test("A removed record closes, an active one stays, and a page above it stays")
    func closeRemoved() {
        let state = state()
        var lookups: [UUID] = []
        state.closeOpenRecord {
            lookups.append($0); return false
        }
        #expect(lookups.isEmpty)
        state.openRecord(spaceID: space, eventID: chosen)
        state.closeOpenRecord { id in
            lookups.append(id)
            return id == chosen
        }
        #expect(lookups == [chosen])
        #expect(state.openRecordID == chosen)

        state.closeOpenRecord { $0 == newest }
        #expect(state.openRecordID == nil)
        #expect(state.path(for: .transactions).isEmpty)

        state.openRecord(spaceID: space, eventID: chosen)
        state.setRecordPanePath([calendar])
        state.closeOpenRecord { $0 == newest }
        #expect(state.path(for: .transactions) == [calendar])
    }

    @Test("A link from the default record keeps that record below, so Back returns to it; a stack page only pushes")
    func linkedRecord() {
        let linked = UUID()
        let link = ShellRoute.transactionEvent(root: .transactions, spaceID: space, eventID: linked)
        let state = state()
        state.openLinkedRecord(link, inRecordPane: true)
        #expect(state.openRecordID == newest)
        #expect(state.recordPanePath == [link])

        let stack = self.state()
        stack.openLinkedRecord(link, inRecordPane: false)
        #expect(stack.path(for: .transactions) == [link])
    }

    @Test("Hidden mode marks no row, also for a record that the person opened")
    func hiddenMarksNoRow() {
        let state = state()
        state.openRecord(spaceID: space, eventID: chosen)
        state.setAmountsHidden(true)
        #expect(state.shownRecordID == nil)
        state.setAmountsHidden(false)
        #expect(state.shownRecordID == chosen)
    }
}
