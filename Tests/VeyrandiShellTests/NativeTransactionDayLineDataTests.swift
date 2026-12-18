import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Day line data of the Transactions root")
struct NativeTransactionDayLineDataTests {
    static func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    static func line(
        _ fixture: TransactionQueryFixture, events: [LedgerEvent], query: NativeTransactionQuery = .init(),
        period: FinancialDateRange? = nil, firstWeekday: Int = 1, categories: [VeyrandiCore.Category] = [],
        rates: [ExchangeRateBasis] = []
    ) throws -> NativeTransactionDayLine? {
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit, fixture.usdUnit],
            events: events,
            catalog: .init(categories: categories, counterparties: [fixture.payee], tags: [fixture.tag]))
        let basis = try CalculationReadBasis(
            spaceID: fixture.space, principal: EntityID<LocalIdentity>(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: fixture.space, generation: .initial))
        let month = try FinancialDateRange(start: day(9, 1), end: day(9, 30))
        let key = NativeTransactionDayLine.Key(
            query: query, period: period ?? month, spaceID: fixture.space, generation: book.generation,
            locale: Locale(identifier: "en_US"), hidden: false, today: fixture.today, currency: .eur, rates: rates,
            firstWeekday: firstWeekday)
        return try NativeTransactionDayLine(key, read: FinancialEngineRead(ledger: book, basis: basis))
    }

    @Test("Only a local save can keep a disabled day line across revisions in the same book")
    func bridge() throws {
        let space = SpaceID()
        let period = try FinancialDateRange(start: Self.day(9, 1), end: Self.day(9, 30))
        func key(_ space: SpaceID, generation: Revision = .initial, hidden: Bool = false)
            -> NativeTransactionDayLine.Key
        {
            .init(
                query: .init(), period: period, spaceID: space, generation: generation,
                locale: Locale(identifier: "en_US"), hidden: hidden, today: period.end, currency: .eur,
                rates: [], firstWeekday: 1)
        }
        let initial = key(space)
        let updated = key(space, generation: Revision(1))
        #expect(initial.canBridge(to: updated, saved: true))
        #expect(!initial.canBridge(to: updated, saved: false))
        #expect(!initial.canBridge(to: key(SpaceID()), saved: true))
        #expect(!initial.canBridge(to: key(space, hidden: true), saved: true))
    }

    @Test("A day has its expense less its refunds, its income, and each record of the list")
    func dayTotals() throws {
        let fixture = try TransactionQueryFixture()
        let events = [
            fixture.expense, fixture.income, fixture.refund, fixture.excluded, fixture.transfer, fixture.future,
        ]
        let data = try #require(try Self.line(fixture, events: events))
        let slot = try #require(data.slot(of: fixture.today))
        #expect(data.line.slots.count == 30)
        #expect(slot == 23)
        #expect(data.line.slots[slot].records == 5)
        #expect(data.line.slots[slot].spent == 9.5)
        #expect(data.line.slots[slot].income == 1250)
        #expect(data.line.marked == 1)
        let totals = NativeTransactionDayLine.Totals(
            exactExpense: try MoneyCalculations.quantity(Money("9.50", currency: .eur)),
            expense: try Money("9.50", currency: .eur), income: try Money("1250", currency: .eur),
            expenseEstimated: false, incomeEstimated: false)
        let later = try Self.day(10, 5)
        #expect(data.totals(of: slot) == totals)
        #expect(data.dates(of: slot) == FinancialDateRange(checkedStart: fixture.today, end: fixture.today))
        #expect(data.slot(of: later) == nil)
        #expect(data.totals(of: 24) == nil)
    }

    @Test("Only the converted expense has an estimate mark")
    func mixedCurrencies() throws {
        let fixture = try TransactionQueryFixture()
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(
                source: "Manual", date: fixture.today, observedAt: Date(timeIntervalSince1970: 1_790_208_000),
                manualOverride: true))
        let data = try #require(try Self.line(fixture, events: [fixture.income, fixture.foreign], rates: [rate]))
        let totals = try #require(data.totals(of: 23))
        #expect(totals.expense == (try Money("6.44", currency: .eur)))
        #expect(totals.expenseEstimated)
        #expect(!totals.incomeEstimated)
    }

    @Test func peakRoundsTheOriginalExpenseOnce() throws {
        let fixture = try TransactionQueryFixture()
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.929"),
            provenance: .init(
                source: "Manual", date: fixture.today, observedAt: Date(timeIntervalSince1970: 1_790_208_000),
                manualOverride: true))
        let data = try #require(try Self.line(fixture, events: [fixture.foreign], rates: [rate]))
        let totals = try #require(data.totals(of: 23))
        #expect(totals.expense == (try Money("6.50", currency: .eur)))
        #expect(totals.exactExpense.wholeUnitMoney == (try Money("7", currency: .eur)))
        #expect(totals.expenseEstimated)
    }

    @Test("A record with no rate makes its day incomplete")
    func missingRate() throws {
        let fixture = try TransactionQueryFixture()
        let data = try #require(try Self.line(fixture, events: [fixture.expense, fixture.foreign]))
        #expect(!data.line.slots[23].complete)
        #expect(data.line.slots[23].spent == 0)
        #expect(data.line.slots[23].records == 2)
        #expect(data.totals(of: 23) == nil)
    }

    @Test("A category filter keeps only the part of a record in that category")
    func categoryFilter() throws {
        let fixture = try TransactionQueryFixture()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: instant)
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("12.50", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let housing = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: fixture.category.id)
        let splits = [
            try ClassificationSplit(
                metadata: metadata, component: reference, amount: Money("10", currency: .eur), category: housing),
            try ClassificationSplit(metadata: metadata, component: reference, amount: Money("2.50", currency: .eur)),
        ]
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.unit, amount: component.amount.negated())
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.today, recordedAt: instant),
            content: .init(components: [component], movements: [movement], classifications: splits))
        let whole = try #require(try Self.line(fixture, events: [event], categories: [fixture.category]))
        #expect(whole.line.slots[23].spent == 12.5)
        #expect(whole.categories == [fixture.category.id])
        #expect(whole.line.slots[23].kind == 0)
        var query = NativeTransactionQuery()
        query.category = housing
        let part = try #require(try Self.line(fixture, events: [event], query: query, categories: [fixture.category]))
        #expect(part.line.slots[23].spent == 10)
        #expect(part.line.slots[23].records == 1)
    }

    @Test("A period of more than 62 days has calendar weeks from the first weekday")
    func weeks() throws {
        let fixture = try TransactionQueryFixture()
        let period = try FinancialDateRange(start: Self.day(7, 1), end: Self.day(9, 30))
        let monday = try #require(try Self.line(fixture, events: [fixture.expense], period: period))
        #expect(monday.line.weeks)
        let ends = try [5, 6, 12, 4, 5, 11].map { try Self.day(7, $0) }
        #expect(monday.dates(of: 0) == FinancialDateRange(checkedStart: period.start, end: ends[0]))
        #expect(monday.dates(of: 1) == FinancialDateRange(checkedStart: ends[1], end: ends[2]))
        #expect(monday.slot(of: fixture.today) == 12)
        #expect(monday.line.slots[12].spent == 12.5)
        let sunday = try #require(try Self.line(fixture, events: [fixture.expense], period: period, firstWeekday: 7))
        #expect(sunday.dates(of: 0) == FinancialDateRange(checkedStart: period.start, end: ends[3]))
        #expect(sunday.dates(of: 1) == FinancialDateRange(checkedStart: ends[4], end: ends[5]))
    }
}
