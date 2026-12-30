import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeNetWorthHistoryTests {
    @Test func sevenCompletePointsDrawALineWithTheRecentRange() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(), today: fixture.today)
        #expect(history.rows.count == 7)
        #expect(history.rows.map(\.date) == (try fixture.dates()))
        #expect(history.rows.map(\.isCurrent) == [false, false, false, false, false, false, true])
        #expect(history.rows[0].change == nil)
        #expect(history.form == .line)
        #expect(history.offersRecentRange)
        #expect(history.comparison.isEmpty)
        #expect(!history.hasGap(in: .all))
        #expect(history.chartRows(in: .all).count == 7)
        #expect(history.chartRows(in: .recent).map(\.date) == Array(try fixture.dates().suffix(4)))
        let current = try #require(history.rows.last)
        #expect(current.netWorth == (try fixture.eur("11059.00")))
        #expect(current.change == (try fixture.eur("2075.78")))
        #expect(!current.estimates.netWorth)
        #expect(history.rows[5].netWorth == (try fixture.eur("8983.22")))
        #expect(history.rows[5].change == (try fixture.eur("223.22")))
        #expect(abs(try #require(history.rows[5].plotted) - 8983.22) < 1e-9)
    }

    @Test func thePageShowsOnlyAnEarlierCalculatedMonthEnd() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        var rows = NativeNetWorthHistory(points: try fixture.points(), today: fixture.today).rows
        rows[2].isSaved = true
        let history = NativeNetWorthHistory(rows: rows)
        #expect(history.pageDate(for: rows[1].date) == rows[1].date)
        #expect(history.pageDate(for: rows[2].date) == nil)
        #expect(history.pageDate(for: fixture.today) == nil)
        #expect(history.pageDate(for: nil) == nil)
        #expect(history.pageDate(for: try fixture.day(1, 15)) == nil)
    }

    @Test func onlyAHoldOrTheShownDateKeepsThePageInThePast() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(), today: fixture.today)
        let july = history.rows[4].date
        let august = history.rows[5].date
        #expect(history.pageDate(after: august, held: true, shown: july) == august)
        #expect(history.pageDate(after: july, held: false, shown: july) == july)
        #expect(history.pageDate(after: august, held: false, shown: july) == nil)
        #expect(history.pageDate(after: nil, held: false, shown: july) == nil)
        #expect(history.pageDate(after: fixture.today, held: true, shown: july) == nil)
    }

    @Test func theChangeOverARangeIsTheLastValueLessTheFirstWithTheirDates() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(), today: fixture.today)
        let all = try #require(history.summary(in: .all))
        #expect(all.first == (try fixture.day(3, 31)))
        #expect(all.last == fixture.today)
        #expect(all.change == (try fixture.eur("4109.00")))
        #expect(!all.isEstimated)
        let recent = try #require(history.summary(in: .recent))
        #expect(recent.first == (try fixture.day(6, 30)))
        #expect(recent.last == fixture.today)
        #expect(recent.change == (try fixture.eur("2639.00")))
    }

    @Test func aMissingMonthKeepsTheRowBreaksTheLineAndHidesTheChangeAcrossIt() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [3]), today: fixture.today)
        #expect(history.rows.count == 7)
        let june = history.rows[3]
        #expect(june.date == (try fixture.day(6, 30)))
        #expect(june.netWorth == nil)
        #expect(june.plotted == nil)
        #expect(june.change == nil)
        #expect(history.rows[4].netWorth == (try fixture.eur("8760.00")))
        #expect(history.rows[4].change == nil)
        #expect(history.rows[5].change == (try fixture.eur("223.22")))
        #expect(history.hasGap(in: .all))
        #expect(history.rows.map { $0.netWorth != nil } == [true, true, true, false, true, true, true])
        #expect(history.form == .line)
        #expect(history.offersRecentRange)
        #expect(history.chartRows(in: .all).count == 7)
        let all = try #require(history.summary(in: .all))
        #expect(all.change == nil)
        let recent = try #require(history.summary(in: .recent))
        #expect(recent.first == (try fixture.day(7, 31)))
        #expect(recent.change == (try fixture.eur("2299.00")))
    }

    @Test func aGapOutsideTheShownRangeDoesNotBreakTheShownLine() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [1]), today: fixture.today)
        #expect(history.offersRecentRange)
        #expect(history.hasGap(in: .all))
        #expect(!history.hasGap(in: .recent))
    }

    @Test func aGapInsideTheRecentRangeBreaksItsLine() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [4]), today: fixture.today)
        #expect(history.offersRecentRange)
        #expect(history.hasGap(in: .recent))
        #expect(history.hasGap(in: .all))
    }

    @Test func aMissingFirstSnapshotBreaksNoLine() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [0]), today: fixture.today)
        #expect(history.form == .line)
        #expect(!history.hasGap(in: .all))
        #expect(!history.hasGap(in: .recent))
    }

    @Test func theComparisonFormHasNoLineToBreak() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [1, 2, 3, 4, 5]), today: fixture.today)
        #expect(history.form == .comparison)
        #expect(!history.hasGap(in: .all))
    }

    @Test func aChangeNeverCrossesAGapEvenWhenTheSourceCarriesOne() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        var points = try fixture.points(missing: [3])
        points[4] = try fixture.point(4, change: "340.00")
        let history = NativeNetWorthHistory(points: points, today: fixture.today)
        #expect(history.rows[4].change == nil)
    }

    @Test func twoCompletePointsGiveTheComparisonAndNoLineOrRange() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [0, 1, 2, 3, 4]), today: fixture.today)
        #expect(history.form == .comparison)
        #expect(history.comparison.map(\.date) == [try fixture.day(8, 31), fixture.today])
        #expect(history.comparison.compactMap(\.netWorth) == (try ["8983.22", "11059.00"].map(fixture.eur)))
        #expect(history.chartRows(in: .all).isEmpty)
        #expect(history.chartRows(in: .recent).isEmpty)
        #expect(!history.offersRecentRange)
        #expect(history.summary(in: .all) == nil)
        #expect(history.rows.count == 7)
    }

    @Test func fewerThanTwoCompletePointsGiveFewerFigures() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let one = NativeNetWorthHistory(points: try fixture.points(missing: [0, 1, 2, 3, 4, 5]), today: fixture.today)
        #expect(one.form == .comparison)
        #expect(one.comparison.map(\.date) == [fixture.today])
        let none = NativeNetWorthHistory(points: try fixture.points(missing: Array(0...6)), today: fixture.today)
        #expect(none.form == .comparison)
        #expect(none.comparison.isEmpty)
        #expect(none.summary(in: .all) == nil)
        let empty = NativeNetWorthHistory(points: [], today: fixture.today)
        #expect(empty.rows.isEmpty)
        #expect(empty.form == .comparison)
    }

    @Test func theRecentRangeIsAbsentWhenFewerThanThreeCompletePointsFallInIt() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [3, 4]), today: fixture.today)
        #expect(history.form == .line)
        #expect(!history.offersRecentRange)
        #expect(history.chartRows(in: .recent).count == 7)
        #expect(history.summary(in: .recent) == history.summary(in: .all))
    }

    @Test func theRecentRangeIsAbsentWhenItHoldsTheWholeHistory() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: Array(try fixture.points().suffix(4)), today: fixture.today)
        #expect(history.form == .line)
        #expect(!history.offersRecentRange)
        #expect(history.chartRows(in: .recent).count == 4)
    }

    @Test func historySubtractsExactBalancesBeforeRoundingTheChange() throws {
        let fixture = try OverviewProjectionFixture()
        let july = try FinancialDate(year: 2026, month: 7, day: 31)
        let august = try FinancialDate(year: 2026, month: 8, day: 31)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("0.01", currency: .usd), date: july)
        let income = try EventComponent(
            metadata: fixture.metadata, purpose: .income, amount: Money("0.02", currency: .usd))
        let payment = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: income.id), unit: unit,
            amount: income.amount)
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: august, recordedAt: fixture.instant),
            content: .init(components: [income], movements: [payment]))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening], events: [event])
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Manual", date: july, observedAt: fixture.instant, manualOverride: true))
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur, rates: [rate],
            valuationInstant: fixture.instant, timeZone: .gmt)
        let capital = try NativeOverviewProjection.calculate(read: fixture.read(book: book), query: query).capital
        let history = NativeNetWorthHistory(points: capital.monthly, today: fixture.today)
        let summary = try #require(history.summary(in: .all))
        #expect(summary.first == july)
        #expect(summary.last == fixture.today)
        #expect(summary.change == (try Money("0.01", currency: .eur)))
        #expect(summary.isEstimated)
    }

    @Test func builtRowsAreKeptInDateOrder() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let june = NativeNetWorthHistory.Row(
            date: try fixture.day(6, 30), assets: nil, liabilities: nil, netWorth: try fixture.eur("8420.00"),
            exactNetWorth: MoneyCalculations.quantity(try fixture.eur("8420.00")),
            change: nil, estimates: .exact, changeEstimated: false,
            isCurrent: false)
        let today = NativeNetWorthHistory.Row(
            date: fixture.today, assets: nil, liabilities: nil, netWorth: try fixture.eur("11059.00"),
            exactNetWorth: MoneyCalculations.quantity(try fixture.eur("11059.00")), change: nil,
            estimates: .exact, changeEstimated: false,
            isCurrent: true)
        let history = NativeNetWorthHistory(rows: [today, june])
        #expect(history.rows.map(\.date) == [june.date, today.date])
        #expect(history.form == .comparison)
    }

    @Test func aPastPeriodHasNoCurrentPoint() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: Array(try fixture.points().dropLast()), today: fixture.today)
        #expect(history.rows.count == 6)
        #expect(history.rows.allSatisfy { !$0.isCurrent })
        #expect(history.offersRecentRange)
        #expect(history.chartRows(in: .recent).map(\.date) == Array(try fixture.dates()[3...5]))
    }

    @Test func rowsComeInDateOrderAndAnEstimateMarksTheRangeChange() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        var points = try fixture.points()
        points[6] = try fixture.point(6, estimated: true)
        let history = NativeNetWorthHistory(points: Array(points.reversed()), today: fixture.today)
        #expect(history.rows.map(\.date) == (try fixture.dates()))
        #expect(history.rows.last?.estimates.netWorth == true)
        #expect(history.summary(in: .all)?.isEstimated == true)
        #expect(history.summary(in: .recent)?.isEstimated == true)
    }
}

struct NativeCapitalBalanceSharesTests {
    @Test func assetsWithALiabilityShareTheBarByTheExactTotals() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let shares = try #require(
            NativeCapitalBalanceShares(
                assets: try fixture.eur("12979.00"), liabilities: try fixture.eur("1920.00"),
                netWorth: try fixture.eur("11059.00")))
        let net = try #require(shares.netWorth)
        #expect(net.canonicalNumerator == "11059")
        #expect(net.canonicalDenominator == "12979")
        #expect(shares.liabilities.canonicalNumerator == "1920")
        #expect(shares.liabilities.canonicalDenominator == "12979")
        #expect(abs(shares.netWorthWeight - 11059.0 / 12979.0) < 1e-6)
        #expect(abs(shares.liabilitiesWeight - 1920.0 / 12979.0) < 1e-6)
    }

    @Test func aNegativeNetWorthDrawsTheLiabilitiesOnly() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let shares = try #require(
            NativeCapitalBalanceShares(
                assets: try fixture.eur("1000.00"), liabilities: try fixture.eur("1500.00"),
                netWorth: try fixture.eur("-500.00")))
        #expect(shares.netWorth == nil)
        #expect(shares.liabilities == .one)
        #expect(shares.netWorthWeight == 0)
        #expect(shares.liabilitiesWeight == 1)
    }

    @Test func noLiabilityLeavesTheWholeBarToTheNetWorth() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let shares = try #require(
            NativeCapitalBalanceShares(
                assets: try fixture.eur("950.00"), liabilities: try fixture.eur("0.00"),
                netWorth: try fixture.eur("950.00")))
        #expect(shares.netWorth == .one)
        #expect(shares.liabilities == .zero)
    }

    @Test func aMissingTotalGivesNoShares() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let assets = try fixture.eur("12979.00")
        let liabilities = try fixture.eur("1920.00")
        let netWorth = try fixture.eur("11059.00")
        #expect(NativeCapitalBalanceShares(assets: nil, liabilities: liabilities, netWorth: netWorth) == nil)
        #expect(NativeCapitalBalanceShares(assets: assets, liabilities: nil, netWorth: netWorth) == nil)
        #expect(NativeCapitalBalanceShares(assets: assets, liabilities: liabilities, netWorth: nil) == nil)
    }

    @Test func noPositiveAssetsGiveNoShares() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let zero = try fixture.eur("0.00")
        #expect(NativeCapitalBalanceShares(assets: zero, liabilities: zero, netWorth: zero) == nil)
        #expect(
            NativeCapitalBalanceShares(
                assets: try fixture.eur("-20.00"), liabilities: zero, netWorth: try fixture.eur("-20.00")) == nil)
    }

    @Test func totalsInAnotherCurrencyGiveNoShares() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let dollars = try Money("100.00", currency: .usd)
        #expect(
            NativeCapitalBalanceShares(
                assets: try fixture.eur("12979.00"), liabilities: dollars, netWorth: try fixture.eur("11059.00"))
                == nil)
    }
}

struct NativeNetWorthHistoryFixture {
    let today: FinancialDate
    private let values = ["6950.00", "7480.00", "7990.00", "8420.00", "8760.00", "8983.22", "11059.00"]
    private let changes = ["550.00", "530.00", "510.00", "430.00", "340.00", "223.22", "2075.78"]

    static func make() throws -> Self { try Self() }

    init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

    func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    func dates() throws -> [FinancialDate] {
        [try day(3, 31), try day(4, 30), try day(5, 31), try day(6, 30), try day(7, 31), try day(8, 31), today]
    }

    func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    func point(_ index: Int, change: String? = nil, estimated: Bool = false) throws -> NativeOverviewCapitalPoint {
        let value = try eur(values[index])
        return .init(
            date: try dates()[index], assets: try value.adding(eur("1920.00")), liabilities: try eur("1920.00"),
            netWorth: value, exactNetWorth: MoneyCalculations.quantity(value),
            change: try eur(change ?? changes[index]),
            estimates: .init(assets: estimated, liabilities: false, netWorth: estimated), changeEstimated: estimated)
    }

    func points(missing: [Int] = []) throws -> [NativeOverviewCapitalPoint] {
        try values.indices.map { index in
            if missing.contains(index) {
                return .init(
                    date: try dates()[index], assets: nil, liabilities: nil, netWorth: nil, exactNetWorth: nil,
                    change: nil,
                    estimates: .exact, changeEstimated: false)
            }
            let after = missing.contains(index - 1)
            let point = try point(index)
            return after
                ? .init(
                    date: point.date, assets: point.assets, liabilities: point.liabilities, netWorth: point.netWorth,
                    exactNetWorth: point.exactNetWorth,
                    change: nil, estimates: .exact, changeEstimated: false) : point
        }
    }
}
