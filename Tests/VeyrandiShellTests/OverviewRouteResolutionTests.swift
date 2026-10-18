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

    @Test("A space names the Overview route of a page")
    func spaceRoute() {
        let space = SpaceID()
        #expect(space.overviewRoute(.trips) == .overview(spaceID: space.rawValue, .trips))
        #expect(space.overviewRoute(.upcoming).destination == .overview)
    }
}

/// The example book, seeded through the public sample dataset into an in-memory repository.
enum SeededOverview {
    static func snapshot() async throws -> NativeOverviewSnapshot {
        let space = SpaceID()
        let owner = EntityID<LocalIdentity>()
        let basis = try CalculationReadBasis(
            spaceID: space, principal: owner, storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial))
        let repository = SeedRepository(read: try FinancialEngineRead(ledger: .init(spaceID: space), basis: basis))
        let dataset = try NativeOverviewSampleDataset(scope: .init(ownerID: owner, spaceID: space), deviceID: UUID())
        let seeded = try await dataset.seed(repository: repository, overviewStore: OverviewContentTestStore())
        let period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 9, day: 1), end: FinancialDate(year: 2026, month: 9, day: 30))
        let query = try NativeOverviewQuery(
            period: period, today: dataset.referenceDate, firstWeekday: 2, reportingCurrency: dataset.reportingCurrency,
            rates: [], valuationInstant: dataset.referenceInstant, timeZone: .gmt)
        return try NativeOverviewProjection.calculate(read: seeded.read, query: query)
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
