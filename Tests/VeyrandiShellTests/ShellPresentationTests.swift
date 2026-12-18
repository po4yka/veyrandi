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
        #expect(Calendar.current.isDate(state.month(reference: nil), equalTo: Date(), toGranularity: .month))
        #expect(state.transactions == TransactionsPresentation())
        #expect(state.transactions.query == NativeTransactionQuery())
        #expect(state.transactions.isSearchPresented == false)
        #expect(state.transactions.selecting == false)
        #expect(state.transactions.selected.isEmpty)
    }

    @Test("A day from the calendar sets the matching month and replaces an old date range")
    func calendarDay() throws {
        let state = makeShellState()
        state.transactions.query.start = try FinancialDate(year: 2026, month: 10, day: 1)
        state.transactions.query.currency = .eur
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        state.showRecords(on: day)
        let month = state.month(reference: nil)
        #expect(Calendar(identifier: .gregorian).component(.month, from: month) == 9)
        #expect(state.transactions.query.day == day)
        #expect(state.transactions.query.start == nil)
        #expect(state.transactions.query.currency == .eur)
    }

    @Test("Overview month and Transactions state survive tab changes")
    func survivesSelectionChanges() throws {
        let state = makeShellState()
        let earlier = try #require(Calendar.current.date(byAdding: .month, value: -2, to: Date()))
        state.selectMonth(earlier)
        state.transactions.query.text = "coffee"
        state.transactions.isSearchPresented = true
        state.transactions.selecting = true
        let event = EntityID<LedgerEvent>()
        state.transactions.selected = [event]

        for destination in RootDestination.allCases {
            state.selection = destination
        }

        #expect(state.month(reference: nil) == earlier)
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
        #expect(next.selectedMonth == nil)
        #expect(Calendar.current.isDate(next.month(reference: nil), equalTo: Date(), toGranularity: .month))
    }
}
