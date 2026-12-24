import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("A month without records on the Transactions root")
struct NativeEmptyMonthStateTests {
    private func period(_ year: Int, _ month: Int) throws -> FinancialDateRange {
        try NativeStoryMonth(year: year, month: month).period
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test("A new book has no month to go to, and the current month waits at today")
    func newBook() throws {
        let state = try NativeEmptyMonthState(period: period(2026, 9), today: day(2026, 9, 24), events: [])
        #expect(state.nearest == nil)
        #expect(!state.future)
        #expect(state.entry == (try day(2026, 9, 24)))
        #expect(state.line.count == 30)
        #expect(state.line.reached == 24)
        #expect(state.entryPlace == state.line.past)
    }

    @Test("A past month waits at its last day, and a future month at its first day")
    func entryDay() throws {
        let today = try day(2026, 9, 24)
        let past = try NativeEmptyMonthState(period: period(2026, 2), today: today, events: [])
        #expect(past.entry == (try day(2026, 2, 28)))
        #expect(past.line.reached == 28)
        #expect(past.entryPlace > 0.95)
        let future = try NativeEmptyMonthState(period: period(2026, 11), today: today, events: [])
        #expect(future.future)
        #expect(future.entry == (try day(2026, 11, 1)))
        #expect(future.line.reached == 0)
        #expect(future.entryPlace < 0.05)
    }

    @Test("The nearest month has its count of records, and the earlier month wins at the same distance")
    func nearest() throws {
        let fixture = try TransactionQueryFixture()
        let events = [fixture.expense, fixture.income, fixture.future]
        let own = try NativeEmptyMonthState(period: period(2026, 9), today: fixture.today, events: events)
        #expect(own.records == 2)
        let before = try NativeEmptyMonthState(period: period(2026, 8), today: fixture.today, events: events)
        #expect(before.records == 0)
        #expect(before.nearest == .init(month: try .init(year: 2026, month: 9), records: 2, earlier: false))
        let after = try NativeEmptyMonthState(period: period(2027, 1), today: fixture.today, events: events)
        #expect(after.nearest == .init(month: try .init(year: 2026, month: 10), records: 1, earlier: true))
        let later = try LedgerEvent(
            id: .init(),
            metadata: fixture.future.metadata,
            dates: .init(financialDate: day(2026, 11, 3), recordedAt: fixture.future.dates.recordedAt),
            content: fixture.future.content)
        let between = try NativeEmptyMonthState(
            period: period(2026, 10), today: fixture.today, events: [fixture.expense, later])
        #expect(between.nearest?.month == (try .init(year: 2026, month: 9)))
        #expect(between.nearest?.earlier == true)
    }

    @Test("Only one new record on a passed day of an empty month is a first mark")
    func firstMark() throws {
        let fixture = try TransactionQueryFixture()
        let query = NativeTransactionQuery()
        func results(_ events: [LedgerEvent]) throws -> NativeTransactionResults {
            let book = try LedgerBook(
                spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit, fixture.usdUnit],
                events: events, catalog: .init(counterparties: [fixture.payee], tags: [fixture.tag]))
            return try query.investigate(
                in: book, locale: Locale(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        }
        func mark(
            from before: [LedgerEvent]?, to after: [LedgerEvent], in events: [LedgerEvent]? = nil
        ) throws -> NativeFirstMark? {
            try NativeFirstMark(
                query: query, before: before.map(results), after: results(after), today: fixture.today,
                events: events ?? after)
        }
        let first = try #require(try mark(from: [], to: [fixture.expense]))
        #expect(first.ofBook)
        #expect(first.record == fixture.expense.id)
        let month = try #require(
            try mark(from: [], to: [fixture.expense], in: [fixture.expense, fixture.future]))
        #expect(!month.ofBook)
        #expect(try mark(from: [fixture.expense], to: [fixture.expense]) == nil)
        #expect(try mark(from: [], to: [fixture.expense, fixture.income]) == nil)
        #expect(try mark(from: nil, to: [fixture.expense]) == nil)
        #expect(try mark(from: [], to: [fixture.future]) == nil)
        let restored = try LedgerEvent(
            id: fixture.expense.id,
            metadata: .init(
                spaceID: fixture.space, revision: Revision.initial.advanced().advanced(),
                createdAt: fixture.expense.metadata.createdAt),
            dates: fixture.expense.dates, content: fixture.expense.content)
        #expect(try mark(from: [], to: [restored]) == nil)
    }
}
