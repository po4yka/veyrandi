import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewMonthChangeTests {
    private func snapshot(
        _ fixture: OverviewProjectionFixture, read: FinancialEngineRead, period: FinancialDateRange? = nil,
        rates: [ExchangeRateBasis] = []
    ) throws -> NativeOverviewSnapshot {
        let query = try NativeOverviewQuery(
            period: period ?? fixture.period, today: fixture.today, reportingCurrency: .eur, rates: rates,
            valuationInstant: fixture.instant, timeZone: .gmt)
        return try NativeOverviewProjection.calculate(read: read, query: query)
    }

    @Test func monthCarriesEachDayOfTheWholePreviousMonthForItsShadow() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.previousDays.count == 31)
        #expect(month.previousDays.first?.date == (try FinancialDate(year: 2026, month: 8, day: 1)))
        #expect(month.previousDays.last?.date == (try FinancialDate(year: 2026, month: 8, day: 31)))
        #expect(month.previousDays[23].netSpending.value == ExactRational(try ExactDecimal("20")))
        #expect(month.previousDays.filter { !$0.netSpending.value.isZero }.count == 1)
    }

    @Test func monthComparesTheSameDaysOfThePreviousMonth() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.period.start == (try FinancialDate(year: 2026, month: 9, day: 1)))
        #expect(month.period.end == fixture.today)
        #expect(month.comparisonPeriod.start == (try FinancialDate(year: 2026, month: 8, day: 1)))
        #expect(month.comparisonPeriod.end == (try FinancialDate(year: 2026, month: 8, day: 24)))
        #expect(month.total?.value == ExactRational(try ExactDecimal("30")))
        #expect(month.previousTotal?.value == ExactRational(try ExactDecimal("20")))
        #expect(month.change?.value == ExactRational(try ExactDecimal("10")))
        #expect(!month.closed)
        #expect(month.missingRates.isEmpty)
        #expect(month.categories.map(\.name) == ["Category 1", "Category 0"])
        #expect(month.categories.first?.change.value == ExactRational(try ExactDecimal("30")))
        #expect(month.categories.last?.change.value == ExactRational(try ExactDecimal("-20")))
        #expect(month.categories.map(\.color) == [.housing, .housing])
        #expect(month.rest == nil)
        let stopped = try #require(month.categories.last)
        let old = read.ledger.events.filter { $0.dates.financialDate < month.period.start }.map(\.id)
        #expect(stopped.currentRecords.isEmpty)
        #expect(stopped.previousRecords == old)
        #expect(month.categories.first?.previousRecords.isEmpty == true)
        #expect(month.categories.first?.currentRecords.count == 1)
    }

    @Test func smallChangesFoldIntoOneExactRest() throws {
        let fixture = try OverviewProjectionFixture()
        let amounts = ["5"] + (1..<9).map { "\($0 * 10).01" }
        let read = try fixture.read(expenses: amounts, firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let month = try #require(try snapshot(fixture, read: read).month)
        let rest = try #require(month.rest)
        #expect(rest.count == 4)
        #expect(month.leading.count == 5)
        let shown = try month.leading.reduce(rest.change) { try $0.adding($1.change) }
        #expect(shown == month.change)
        #expect(try rest.current.subtracting(rest.previous) == rest.change)
    }

    @Test func sixChangedCategoriesStayUnfolded() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(
            expenses: ["5", "10", "20", "30", "40", "50"], firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.rest == nil)
        #expect(month.leading.count == 6)
    }

    @Test func spendingAfterTheSameDayOfThePreviousMonthIsNotCompared() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 8, day: 25))
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.previousTotal == nil)
        #expect(month.change == nil)
        #expect(!month.hasPreviousSpending)
        #expect(month.categories.isEmpty)
    }

    @Test func aClosedMonthComparesWholeMonths() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(
            expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 7, day: 31))
        let august = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 8, day: 1), end: FinancialDate(year: 2026, month: 8, day: 31))
        let month = try #require(try snapshot(fixture, read: read, period: august).month)
        #expect(month.closed)
        #expect(month.comparesMonths)
        #expect(month.period == august)
        #expect(month.comparisonPeriod.end == (try FinancialDate(year: 2026, month: 7, day: 31)))
        #expect(month.previousTotal?.value == ExactRational(try ExactDecimal("20")))
        #expect(month.total?.value == ExactRational.zero)
    }

    @Test func aWeekDoesNotCompareMonths() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20"])
        let day = { try FinancialDate(year: 2026, month: 8, day: $0) }
        for first in [1, 10] {
            let week = try FinancialDateRange(start: day(first), end: day(first + 6))
            let month = try #require(try snapshot(fixture, read: read, period: week).month)
            #expect(!month.comparesMonths)
        }
    }

    @Test func aFutureMonthHasNoComparison() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20"])
        let october = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 10, day: 1), end: FinancialDate(year: 2026, month: 10, day: 31))
        #expect(try snapshot(fixture, read: read, period: october).month == nil)
    }

    @Test func leftOffersABudgetOnlyInTheCurrentMonthOfABookWithNoBudget() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20"])
        #expect(try snapshot(fixture, read: read).left == .noBudget)
        let august = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 8, day: 1), end: FinancialDate(year: 2026, month: 8, day: 31))
        #expect(try snapshot(fixture, read: read, period: august).left == nil)
    }

    private func adding(
        usd purpose: ComponentPurpose, on date: FinancialDate, to base: FinancialEngineRead,
        _ fixture: OverviewProjectionFixture
    ) throws -> FinancialEngineRead {
        let account = try Account(metadata: fixture.metadata, name: "Card", type: .bank)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: account.id), currency: .usd)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: purpose, amount: Money("12", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: unit,
            amount: purpose == .expense ? component.amount.negated() : component.amount)
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("100", currency: .usd),
            date: FinancialDate(year: 2026, month: 8, day: 1))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.ledger.accounts + [account], units: base.ledger.units + [unit],
            openings: base.ledger.openings + [opening], events: base.ledger.events + [event],
            catalog: base.ledger.catalog)
        return try fixture.read(book: book)
    }

    @Test func aRecordWithNoRateMakesTheComparisonIncomplete() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try adding(
            usd: .expense, on: FinancialDate(year: 2026, month: 8, day: 10), to: fixture.read(expenses: ["30"]),
            fixture)
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.isIncomplete)
        #expect(month.missingRates == [.usd])
        #expect(month.change == nil)
        #expect(month.categories.isEmpty)
    }

    @Test func aRecordWithNoRateAfterTheComparedDaysRemovesTheShadow() throws {
        let fixture = try OverviewProjectionFixture()
        let base = try fixture.read(expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let read = try adding(usd: .expense, on: FinancialDate(year: 2026, month: 8, day: 30), to: base, fixture)
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.change != nil)
        #expect(month.previousDays.isEmpty)
        #expect(month.shadowDays == nil)
    }

    @Test func onlyTheConvertedCategoryIsAnEstimate() throws {
        let fixture = try OverviewProjectionFixture()
        let base = try fixture.read(expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let read = try adding(usd: .expense, on: FinancialDate(year: 2026, month: 9, day: 10), to: base, fixture)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(
                source: "Manual", date: FinancialDate(year: 2026, month: 9, day: 1), observedAt: fixture.instant,
                manualOverride: true))
        let month = try #require(try snapshot(fixture, read: read, rates: [rate]).month)
        #expect(month.estimates.change)
        #expect(month.categories.count == 3)
        #expect(month.categories.filter(\.estimates.change).map(\.categoryID) == [nil])
    }

    @Test func anIncomeWithNoRateMakesTheComparisonIncomplete() throws {
        let fixture = try OverviewProjectionFixture()
        let base = try fixture.read(expenses: ["20", "30"], firstDate: FinancialDate(year: 2026, month: 8, day: 24))
        let read = try adding(usd: .income, on: FinancialDate(year: 2026, month: 9, day: 10), to: base, fixture)
        let month = try #require(try snapshot(fixture, read: read).month)
        #expect(month.isIncomplete)
        #expect(month.missingRates == [.usd])
        #expect(month.hasPreviousSpending)
        #expect(month.change == nil)
    }
}
