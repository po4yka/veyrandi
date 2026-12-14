import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceSnapshotBuilderTests {
    @Test func cashFlowSumsRecordedExpensePerMondayWeekOfTheMonth() throws {
        let fixture = try SystemSurfaceFixture()
        let flow = try #require(try fixture.content(fixture.input())?.cashFlow)
        #expect(flow.period == (try FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 30))))
        #expect(flow.expense?.money == (try fixture.eur("100.50")))
        #expect(flow.income?.money == (try fixture.eur("1000")))
        #expect(flow.difference?.money == (try fixture.eur("899.50")))
        let starts = try [1, 7, 14, 21, 28].map { try fixture.day(9, $0) }
        let ends = try [6, 13, 20, 27, 30].map { try fixture.day(9, $0) }
        #expect(flow.weeks.map(\.dates.start) == starts)
        #expect(flow.weeks.map(\.dates.end) == ends)
        #expect(
            flow.weeks.map(\.expense?.money)
                == [try fixture.eur("40"), try fixture.eur("30.50"), try fixture.eur("0"), try fixture.eur("30"), nil])
        #expect(flow.weeks.map(\.hasIncome) == [false, true, false, false, false])
        #expect(flow.weeks.map(\.isCurrent) == [false, false, false, true, false])
    }

    @Test func mainBudgetIsTheFirstActiveExpenseLimitBudgetWithSixDaysLeft() throws {
        let fixture = try SystemSurfaceFixture()
        let budget = try #require(try fixture.content(fixture.input())?.budget)
        #expect(budget.budgetID == fixture.food.budget.id.rawValue)
        #expect(budget.period == (try FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 30))))
        #expect(budget.daysLeft == 6)
        #expect(budget.limit?.money == (try fixture.eur("500")))
        #expect(budget.spent?.money == (try fixture.eur("100.50")))
        #expect(budget.remaining?.money == (try fixture.eur("399.50")))
        #expect(budget.isOver == false)
        #expect(budget.cumulative.count == 24)
        #expect(budget.cumulative.last == 100.5)
    }

    @Test func accountsTotalNeedsEveryConvertedRow() throws {
        let fixture = try SystemSurfaceFixture()
        let missing = try #require(try fixture.content(fixture.input())?.accounts)
        #expect(missing.rows.map(\.name) == ["Bank", "Dollars"])
        #expect(missing.rows.map(\.original?.money) == [try fixture.eur("5899.50"), try Money("1000", currency: .usd)])
        #expect(missing.rows.last?.converted == nil)
        #expect(missing.total == nil)
        #expect(missing.missingRates == 1)
        #expect(missing.ratesDate == nil)

        let converted = try #require(try fixture.content(fixture.input(rates: [fixture.dollarRate()]))?.accounts)
        #expect(converted.rows.last?.converted == .init(try fixture.eur("900"), isEstimated: true))
        #expect(converted.total == .init(try fixture.eur("6799.50"), isEstimated: true))
        #expect(converted.missingRates == 0)
        #expect(converted.ratesDate == (try fixture.day(9, 20)))
    }

    @Test func accountsLeaveOutAnAccountOutsideTotals() throws {
        let fixture = try SystemSurfaceFixture()
        let accounts = try #require(try fixture.content(fixture.input(dollarsInTotals: false))?.accounts)
        #expect(accounts.rows.map(\.name) == ["Bank"])
        #expect(accounts.total == .init(try fixture.eur("5899.50"), isEstimated: false))
        #expect(accounts.missingRates == 0)
    }

    @Test func theWidgetTrendKeepsGapsAndDoesNotMoveTheLastValueToToday() throws {
        let fixture = try SystemSurfaceFixture()
        let missing = try #require(try fixture.content(fixture.input())?.netWorth)
        let converted = try #require(try fixture.content(fixture.input(rates: [fixture.dollarRate()]))?.netWorth)
        #expect(!missing.trend.isEmpty)
        #expect(missing.trend.count == converted.trend.count)
        #expect(missing.trend.last == .some(nil))
        #expect(converted.trend.last == .some(6799.50))

        let worth = SystemSurfaceNetWorth(
            value: nil, change: nil, changeSince: nil, trend: [nil, 10, 20, nil, 0, nil])
        let restored = try JSONDecoder().decode(SystemSurfaceNetWorth.self, from: JSONEncoder().encode(worth))
        #expect(restored.trendRuns == [1..<3, 4..<5])
        #expect(restored.trend == [nil, 10, 20, nil, 0, nil])
    }

    @Test func upcomingKeepsTheFourteenDayHorizonAndOneCurrencyTotal() throws {
        let fixture = try SystemSurfaceFixture()
        let events =
            try fixture.monthEvents() + [
                try fixture.event("25", 9, 30, note: "Rent"), try fixture.event("60", 10, 8, note: "Late"),
            ]
        let upcoming = try #require(try fixture.content(fixture.input(events: events))?.upcoming)
        #expect(upcoming.horizonEnd == (try fixture.day(10, 7)))
        #expect(try upcoming.coversNext14Days(on: fixture.day(9, 24)))
        #expect(try !upcoming.coversNext14Days(on: fixture.day(9, 25)))
        #expect(upcoming.items.map(\.title) == ["Rent"])
        #expect(upcoming.items.first?.accountName == "Bank")
        #expect(upcoming.total?.money == (try fixture.eur("25")))

        let mixed = events + [try fixture.event("5", 10, 2, note: "Dollars", dollars: true)]
        let other = try #require(try fixture.content(fixture.input(events: mixed))?.upcoming)
        #expect(other.items.map(\.title) == ["Rent", "Dollars"])
        #expect(other.total == nil)
    }

    @Test func upcomingListsOnlyRecordsWithSpendingAndKeepsTheirTotal() throws {
        let fixture = try SystemSurfaceFixture()
        let events =
            try fixture.monthEvents() + [
                try fixture.event("25", 9, 30, note: "Rent"),
                try fixture.event("500", 10, 1, purpose: .income, note: "Salary"),
                try fixture.event("3", 10, 2, purpose: .fee, note: "Card fee"),
            ]
        let upcoming = try #require(try fixture.content(fixture.input(events: events))?.upcoming)
        #expect(upcoming.items.map(\.title) == ["Rent", "Card fee"])
        #expect(upcoming.total?.money == (try fixture.eur("28")))
    }

    @Test func tripIsTheOneInProgressElseTheNextOpenOne() throws {
        let fixture = try SystemSurfaceFixture()
        let ended = try fixture.trip("Ended", from: fixture.day(9, 1), to: fixture.day(9, 3))
        let next = try fixture.trip("Next", from: fixture.day(10, 1), to: fixture.day(10, 4))
        let later = try fixture.trip("Later", from: fixture.day(11, 1), to: fixture.day(11, 4))
        let closed = try fixture.trip("Closed", from: fixture.day(9, 20), to: fixture.day(9, 28), closed: true)
        let current = try fixture.trip("Now", from: fixture.day(9, 22), to: fixture.day(9, 26))
        let upcoming = try fixture.content(fixture.input(trips: [later, ended, closed, next]))?.trip
        #expect(upcoming?.name == "Next")
        let chosen = try fixture.content(fixture.input(trips: [next, current]))?.trip
        #expect(chosen?.name == "Now")
        #expect(chosen?.planned?.money == (try fixture.eur("900")))
        #expect(chosen?.spent?.money == (try fixture.eur("0")))
    }

    @Test func shownSnapshotCarriesTheNameAndTheAmountLeftOfTheBudget() throws {
        let fixture = try SystemSurfaceFixture()
        let snapshot = SystemSurfaceSnapshotBuilder.snapshot(try fixture.input())
        #expect(SystemSurfaceDisplay.disclosure(snapshot) == .shown)
        let json = try #require(String(bytes: SystemSurfaceSnapshotFile.encode(snapshot), encoding: .utf8))
        let budget = try #require(snapshot.spaces.first?.budget)
        #expect(json.contains("\"\(budget.name)\""))
        #expect(json.contains("\"399.5\"") || json.contains("\"399.50\""))
        #expect(budget.daysLeft == 6)
    }

    @Test func hiddenSnapshotHoldsNoAmountAndNoFinancialMark() throws {
        let fixture = try SystemSurfaceFixture()
        let trip = try fixture.trip("Now", from: fixture.day(9, 22), to: fixture.day(9, 26))
        let snapshot = SystemSurfaceSnapshotBuilder.snapshot(
            try fixture.input(rates: [fixture.dollarRate()], trips: [trip], hidden: true))
        guard case .ready(let content) = snapshot.state else {
            Issue.record("A hidden snapshot keeps its content.")
            return
        }
        #expect(SystemSurfaceDisplay.disclosure(snapshot) == .hidden)
        #expect(content.budget?.daysLeft == 6)
        #expect(content.trip?.name == "Now")
        #expect(content.accounts?.rows.count == 2)
        let json = try #require(String(bytes: SystemSurfaceSnapshotFile.encode(snapshot), encoding: .utf8))
        for key in ["\"amount\"", "\"isEstimated\"", "\"isOver\"", "\"hasIncome\":true", "5899", "100.5"] {
            #expect(!json.contains(key), "\(key)")
        }
        #expect(json.contains("\"cumulative\":[]"))
        #expect(json.contains("\"trend\":[]"))
    }

    @Test func hiddenSnapshotHoldsNoSpendingCategory() throws {
        let fixture = try SystemSurfaceFixture()
        func categories(hidden: Bool) throws -> [SystemSurfaceCashFlow.Category]? {
            let snapshot = SystemSurfaceSnapshotBuilder.snapshot(try fixture.input(hidden: hidden))
            guard case .ready(let content) = snapshot.state else { return nil }
            return content.cashFlow?.categories
        }
        #expect(try categories(hidden: false)?.isEmpty == false)
        #expect(try categories(hidden: true)?.isEmpty == true)
    }

    @Test func lockedSnapshotHoldsNoContent() throws {
        let fixture = try SystemSurfaceFixture()
        let snapshot = SystemSurfaceSnapshotBuilder.snapshot(try fixture.input(locked: true))
        #expect(snapshot.state == .locked)
        #expect(SystemSurfaceDisplay.disclosure(snapshot) == .locked)
        let json = try #require(String(bytes: SystemSurfaceSnapshotFile.encode(snapshot), encoding: .utf8))
        #expect(!json.contains("Home"))
        #expect(!json.contains("Food"))
        let unavailable = SystemSurfaceSnapshotBuilder.unavailable(
            .noSpace, appLocked: true, day: try fixture.today, timeZone: .gmt, now: fixture.now,
            localeIdentifier: "en", amountsHidden: false)
        #expect(unavailable.state == .locked)
    }

    @Test func missingReportingCurrencyGivesTheUnavailableState() throws {
        let fixture = try SystemSurfaceFixture()
        let input = try fixture.input(reporting: nil)
        #expect(try SystemSurfaceSnapshotBuilder.content(input) == nil)
        #expect(SystemSurfaceSnapshotBuilder.snapshot(input).state == .unavailable(.noReportingCurrency))
    }
}
