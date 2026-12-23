import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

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

    @Test("The Other row of the strip resolves to the records of the smaller categories")
    func otherRowRecords() async throws {
        let snapshot = try await SeededOverview.snapshot()
        #expect(snapshot.categories.count == 7)
        let other = OverviewRoute.CategorySelector(categoryID: nil, isOther: true, scope: .month)
        let expected = Set(snapshot.categories.dropFirst(4).flatMap(\.eventIDs))
        #expect(!expected.isEmpty)
        #expect(OverviewRouteResolution.category(other, in: snapshot) == expected)
    }

    @Test("A month comparison row resolves to its category, and an unknown category does not")
    func monthChangeRecords() async throws {
        let month = try #require(try await SeededOverview.snapshot(month: 10).month)
        let row = try #require(month.categories.first)
        #expect(OverviewRouteResolution.monthChange(row.categoryID?.rawValue, in: month) == row)
        #expect(OverviewRouteResolution.monthChange(UUID(), in: month) == nil)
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

    @Test("A saved month end fills a day that records cannot calculate, with no change on it or across it")
    func capitalSnapshotAcrossASavedMonthEnd() async throws {
        let snapshot = try await SeededOverview.snapshot()
        let savedDay = try FinancialDate(year: 2026, month: 5, day: 31)
        let may = try #require(OverviewRouteResolution.capitalSnapshot(savedDay, in: snapshot))
        #expect(may.point.isSaved)
        #expect(may.point.assets == (try Money("11085.25", currency: .eur)))
        #expect(may.point.liabilities == (try Money("2220", currency: .eur)))
        #expect(may.point.netWorth == (try Money("8865.25", currency: .eur)))
        #expect(may.change == nil)
        #expect(!may.isCurrent)

        let monthEnd = try FinancialDate(year: 2026, month: 6, day: 30)
        let june = try #require(OverviewRouteResolution.capitalSnapshot(monthEnd, in: snapshot))
        #expect(!june.point.isSaved)
        #expect(june.point.netWorth == (try Money("9445.25", currency: .eur)))
        #expect(june.change == nil, "No change is derived across the saved 31 May month end.")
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

enum SeededOverview {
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

    static func snapshot(month: Int = 9) async throws -> NativeOverviewSnapshot {
        let (read, dataset) = try await seeded()
        let today = try FinancialDate(year: 2026, month: month, day: dataset.referenceDate.day)
        let query = try NativeOverviewQuery(
            period: NativeStoryMonth(containing: today).period, today: today, firstWeekday: 2,
            reportingCurrency: dataset.reportingCurrency,
            rates: dataset.manualRates().map(\.basis), valuationInstant: dataset.referenceInstant, timeZone: .gmt)
        return try NativeOverviewProjection.calculate(read: read, query: query)
    }
}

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
