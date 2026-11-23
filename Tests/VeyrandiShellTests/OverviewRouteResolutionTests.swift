import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

/// Resolution of Overview route subjects in a populated result: the example book seeded through the public
/// sample dataset, calculated for its reference month.
@Suite("Overview route resolution")
struct OverviewRouteResolutionTests {
    @Test("A day with records resolves to exactly those records")
    func dayRecords() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let day = try #require(snapshot.days.first { !$0.eventIDs.isEmpty })
        #expect(OverviewRouteResolution.day(day.date, in: snapshot) == Set(day.eventIDs))
        let outside = try FinancialDate(year: 2020, month: 1, day: 1)
        #expect(OverviewRouteResolution.day(outside, in: snapshot) == nil)
    }

    @Test("A category selector names the same category row again")
    func categoryRecords() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let category = try #require(snapshot.categories.first)
        let selector = OverviewRouteResolution.selector(for: category, scope: .month)
        #expect(selector.categoryID == category.categoryID?.rawValue)
        #expect(selector.isOther == category.isOther)
        #expect(selector.scope == .month)
        #expect(OverviewRouteResolution.category(selector, in: snapshot) == Set(category.eventIDs))
        if let weekly = snapshot.week.categories.first {
            let weekSelector = OverviewRouteResolution.selector(for: weekly, scope: .week)
            #expect(OverviewRouteResolution.category(weekSelector, in: snapshot) == Set(weekly.eventIDs))
        }
        let unknown = OverviewRoute.CategorySelector(categoryID: UUID(), isOther: false, scope: .month)
        #expect(OverviewRouteResolution.category(unknown, in: snapshot) == nil)
    }

    /// The example month has seven categories, so the strip and its rows show the largest four and one Other row
    /// for Travel 48.03, Health 18.13, and Subscriptions 51.84 (118.00).
    @Test("The Other row of the strip resolves to the records of the smaller categories")
    func otherRowRecords() async throws {
        let snapshot = try await SeededOverview.snapshot()
        #expect(snapshot.categories.count == 7)
        let other = OverviewRoute.CategorySelector(categoryID: nil, isOther: true, scope: .month)
        let expected = Set(snapshot.categories.dropFirst(4).flatMap(\.eventIDs))
        #expect(!expected.isEmpty)
        #expect(OverviewRouteResolution.category(other, in: snapshot) == expected)
    }

    @Test("Income, expense and period records come from the report rows")
    func flowRecords() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let period = OverviewRouteResolution.period(in: snapshot)
        let income = OverviewRouteResolution.flow(.income, in: snapshot)
        let expense = OverviewRouteResolution.flow(.expense, in: snapshot)
        #expect(!period.isEmpty)
        #expect(!expense.isEmpty)
        #expect(income.isSubset(of: period))
        #expect(expense.isSubset(of: period))
        #expect(income.isDisjoint(with: expense))
    }

    /// The example book on 24 September 2026. The fund has no quote before 31 August, so the snapshots from 31
    /// March to 31 July are incomplete. On 31 August the assets are 8,700.00 + 1,123.22 (the two openings of 1
    /// April) + 1,080.00 (one fund unit at the quote of that day) = 10,903.22, the liability is the 1,920.00 loan,
    /// and the net worth is 8,983.22. By 24 September the Everyday account has booked 3,410.00 of income (2,200.00
    /// and 1,210.00) and 1,378.22 of expenses (Housing 752.50, Groceries 243.10, Eating out 168.40, Transport
    /// 96.22, Travel 48.03, Health 18.13, Subscriptions 51.84), so the cash is 9,823.22 + 2,031.78 = 11,855.00. The
    /// fund unit is quoted at 1,124.00, so the assets are 12,979.00, the net worth is 11,059.00, and the change
    /// since 31 August is 11,059.00 - 8,983.22 = 2,075.78.
    @Test("A Net worth snapshot resolves to the figures of its day, and today is current")
    func capitalSnapshotOfTodayAndOfAMonthEnd() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let current = try #require(OverviewRouteResolution.capitalSnapshot(today, in: snapshot))
        #expect(current.point.date == today)
        #expect(current.point.assets == (try Money("13801.5", currency: .eur)))
        #expect(current.point.liabilities == (try Money("1920", currency: .eur)))
        #expect(current.point.netWorth == (try Money("11881.5", currency: .eur)))
        #expect(current.change == (try Money("2023.03", currency: .eur)))
        #expect(current.isCurrent)

        let monthEnd = try FinancialDate(year: 2026, month: 8, day: 31)
        let august = try #require(OverviewRouteResolution.capitalSnapshot(monthEnd, in: snapshot))
        #expect(august.point.date == monthEnd)
        #expect(august.point.assets == (try Money("11778.47", currency: .eur)))
        #expect(august.point.liabilities == (try Money("1920", currency: .eur)))
        #expect(august.point.netWorth == (try Money("9858.47", currency: .eur)))
        #expect(!august.isCurrent)
    }

    @Test("A snapshot after an incomplete one has no change, and an incomplete snapshot is still found")
    func capitalSnapshotAcrossAGap() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let monthEnd = try FinancialDate(year: 2026, month: 8, day: 31)
        let august = try #require(OverviewRouteResolution.capitalSnapshot(monthEnd, in: snapshot))
        #expect(august.change == nil, "The 31 July snapshot is incomplete, so no change is inferred across it.")

        let incompleteDay = try FinancialDate(year: 2026, month: 7, day: 31)
        let july = try #require(OverviewRouteResolution.capitalSnapshot(incompleteDay, in: snapshot))
        #expect(july.point.netWorth == nil)
        #expect(july.change == nil)
        #expect(!july.isCurrent)
    }

    @Test("A day that is not a snapshot of the history resolves to nothing")
    func capitalSnapshotOfAMissingDay() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let betweenSnapshots = try FinancialDate(year: 2026, month: 9, day: 23)
        #expect(OverviewRouteResolution.capitalSnapshot(betweenSnapshots, in: snapshot) == nil)
        let outside = try FinancialDate(year: 2020, month: 1, day: 1)
        #expect(OverviewRouteResolution.capitalSnapshot(outside, in: snapshot) == nil)
    }

    @Test("A space names the Overview route of a page")
    func spaceRoute() {
        let space = SpaceID()
        #expect(space.overviewRoute(.trips) == .overview(spaceID: space.rawValue, .trips))
        #expect(space.overviewRoute(.upcoming).destination == .overview)
    }
}

/// The example book, seeded through the public sample dataset into an in-memory repository.
enum SeededOverview {
    /// The seeded read of the example book and the dataset that made it.
    static func seeded() async throws -> (read: FinancialEngineRead, dataset: NativeOverviewSampleDataset) {
        let space = SpaceID()
        let owner = EntityID<LocalIdentity>()
        let basis = try CalculationReadBasis(
            spaceID: space, principal: owner, storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial))
        let repository = SeedRepository(read: try FinancialEngineRead(ledger: .init(spaceID: space), basis: basis))
        let dataset = try NativeOverviewSampleDataset(scope: .init(ownerID: owner, spaceID: space), deviceID: UUID())
        let seeded = try await dataset.seed(repository: repository, overviewStore: OverviewContentTestStore())
        return (seeded.read, dataset)
    }

    static func snapshot() async throws -> NativeOverviewSnapshot {
        let (read, dataset) = try await seeded()
        let period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 9, day: 1), end: FinancialDate(year: 2026, month: 9, day: 30))
        let query = try NativeOverviewQuery(
            period: period, today: dataset.referenceDate, firstWeekday: 2, reportingCurrency: dataset.reportingCurrency,
            rates: dataset.manualRates().map(\.basis), valuationInstant: dataset.referenceInstant, timeZone: .gmt)
        return try NativeOverviewProjection.calculate(read: read, query: query)
    }
}

/// Applies every commit to the in-memory book and advances the store generation.
private actor SeedRepository: LedgerRepository {
    private var value: FinancialEngineRead

    init(read: FinancialEngineRead) { value = read }

    func read(spaceID: SpaceID) async throws -> FinancialEngineRead { value }

    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        let applied = try value.ledger.applying(command, at: instant)
        let old = value.basis
        value = try .init(
            ledger: applied.book,
            basis: .init(
                spaceID: old.spaceID, principal: old.principal, storeID: old.storeID,
                storeGeneration: applied.book.generation, accessRevision: old.accessRevision))
        return try .init(application: applied, read: value)
    }
}
