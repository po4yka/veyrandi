import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Destination presentation state")
@MainActor
struct ShellPresentationTests {
    @Test("A new state shows the current month, an empty query, no search, and no selection")
    func defaults() {
        let state = makeShellState()
        #expect(Calendar.current.isDate(state.overviewMonth, equalTo: Date(), toGranularity: .month))
        #expect(state.transactions == TransactionsPresentation())
        #expect(state.transactions.query == NativeTransactionQuery())
        #expect(state.transactions.isSearchPresented == false)
        #expect(state.transactions.selecting == false)
        #expect(state.transactions.selected.isEmpty)
    }

    @Test("Overview month and Transactions state survive tab changes")
    func survivesSelectionChanges() throws {
        let state = makeShellState()
        let earlier = try #require(Calendar.current.date(byAdding: .month, value: -2, to: Date()))
        state.overviewMonth = earlier
        state.transactions.query.text = "coffee"
        state.transactions.isSearchPresented = true
        state.transactions.selecting = true
        let event = EntityID<LedgerEvent>()
        state.transactions.selected = [event]

        for destination in RootDestination.allCases {
            state.selection = destination
        }

        #expect(state.overviewMonth == earlier)
        #expect(state.transactions.query.text == "coffee")
        #expect(state.transactions.isSearchPresented)
        #expect(state.transactions.selecting)
        #expect(state.transactions.selected == [event])
    }

    @Test("Another state starts from the defaults again")
    func freshStateResets() {
        let state = makeShellState()
        state.transactions.query.text = "rent"
        let next = makeShellState()
        #expect(next.transactions.query.text.isEmpty)
        #expect(Calendar.current.isDate(next.overviewMonth, equalTo: Date(), toGranularity: .month))
    }
}
