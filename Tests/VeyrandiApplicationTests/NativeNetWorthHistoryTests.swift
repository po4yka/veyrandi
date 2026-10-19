import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The net worth history reads the month-end snapshots and today of the Capital projection. Every expected
/// value below is calculated by hand from the amounts of the test: the six month ends 6950.00, 7480.00,
/// 7990.00, 8420.00, 8760.00, and 8983.22 and today 11059.00 give the changes 530.00, 510.00, 430.00, 340.00,
/// 223.22, and 2075.78, and 11059.00 less 6950.00 is 4109.00.
struct NativeNetWorthHistoryTests {
    @Test func sevenCompletePointsDrawALineWithTheRecentRange() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let history = NativeNetWorthHistory(points: try fixture.points(), today: fixture.today)
        #expect(history.rows.count == 7)
        #expect(history.rows.map(\.date) == (try fixture.dates()))
        #expect(history.rows.map(\.isCurrent) == [false, false, false, false, false, false, true])
        // The change of March is measured against February, which is not in the list, so no basis is shown.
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
        #expect(!current.isEstimated)
        #expect(history.rows[5].netWorth == (try fixture.eur("8983.22")))
        #expect(history.rows[5].change == (try fixture.eur("223.22")))
        #expect(abs(try #require(history.rows[5].plotted) - 8983.22) < 1e-9)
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
        // April is missing: All crosses the gap, but the recent range (June to today) does not.
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [1]), today: fixture.today)
        #expect(history.offersRecentRange)
        #expect(history.hasGap(in: .all))
        #expect(!history.hasGap(in: .recent))
    }

    @Test func aGapInsideTheRecentRangeBreaksItsLine() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        // July is missing: the recent range holds June, August, and today, and July lies between June and August.
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [4]), today: fixture.today)
        #expect(history.offersRecentRange)
        #expect(history.hasGap(in: .recent))
        #expect(history.hasGap(in: .all))
    }

    @Test func aMissingFirstSnapshotBreaksNoLine() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        // March is missing: no complete snapshot lies before it, so the line starts at April.
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [0]), today: fixture.today)
        #expect(history.form == .line)
        #expect(!history.hasGap(in: .all))
        #expect(!history.hasGap(in: .recent))
    }

    @Test func theComparisonFormHasNoLineToBreak() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        // Only March and today are complete, so the rows hold a gap but no line draws.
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
        // June and July are missing, so the recent range holds only August and today.
        let history = NativeNetWorthHistory(points: try fixture.points(missing: [3, 4]), today: fixture.today)
        #expect(history.form == .line)
        #expect(!history.offersRecentRange)
        #expect(history.chartRows(in: .recent).count == 7)
        #expect(history.summary(in: .recent) == history.summary(in: .all))
    }

    @Test func theRecentRangeIsAbsentWhenItHoldsTheWholeHistory() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        // Four points: the three last month ends and today are the whole history.
        let history = NativeNetWorthHistory(points: Array(try fixture.points().suffix(4)), today: fixture.today)
        #expect(history.form == .line)
        #expect(!history.offersRecentRange)
        #expect(history.chartRows(in: .recent).count == 4)
    }

    @Test func builtRowsAreKeptInDateOrder() throws {
        let fixture = try NativeNetWorthHistoryFixture.make()
        let june = NativeNetWorthHistory.Row(
            date: try fixture.day(6, 30), netWorth: try fixture.eur("8420.00"), change: nil, isEstimated: false,
            isCurrent: false)
        let today = NativeNetWorthHistory.Row(
            date: fixture.today, netWorth: try fixture.eur("11059.00"), change: nil, isEstimated: false,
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
        #expect(history.rows.last?.isEstimated == true)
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

/// Seven snapshots: the month ends of March to August 2026 and today, 24 September. A snapshot index is the
/// position in that order. The month change of a snapshot is the change the Capital projection reports; the
/// first one is measured against a hidden earlier month of 6400.00.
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

    /// One snapshot; `change` replaces the change of the fixture, `estimated` sets the estimate flag.
    func point(_ index: Int, change: String? = nil, estimated: Bool = false) throws -> NativeOverviewCapitalPoint {
        let value = try eur(values[index])
        return .init(
            date: try dates()[index], assets: try value.adding(eur("1920.00")), liabilities: try eur("1920.00"),
            netWorth: value, change: try eur(change ?? changes[index]), isEstimated: estimated)
    }

    /// The seven snapshots; a missing one has no totals and no change, as the Capital projection reports it, and
    /// the change of the snapshot after it is unavailable.
    func points(missing: [Int] = []) throws -> [NativeOverviewCapitalPoint] {
        try values.indices.map { index in
            if missing.contains(index) {
                return .init(
                    date: try dates()[index], assets: nil, liabilities: nil, netWorth: nil, change: nil,
                    isEstimated: false)
            }
            let after = missing.contains(index - 1)
            let point = try point(index)
            return after
                ? .init(
                    date: point.date, assets: point.assets, liabilities: point.liabilities, netWorth: point.netWorth,
                    change: nil, isEstimated: false) : point
        }
    }
}
