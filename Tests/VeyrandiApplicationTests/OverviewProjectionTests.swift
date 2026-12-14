import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewProjectionTests {
    @Test func snapshotKeepsWholeMonthDaysAndCurrentIndependentCapital() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20", "30"])
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur,
            valuationInstant: fixture.instant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: read, query: query)
        #expect(snapshot.basis == read.basis)
        #expect(snapshot.days.count == 30)
        #expect(snapshot.days.filter(\.canSelect).count == 24)
        #expect(snapshot.days.last?.canSelect == false)
        #expect(snapshot.days[23].netSpending.value == ExactRational(try ExactDecimal("50")))
        #expect(snapshot.week.period.start == (try FinancialDate(year: 2026, month: 9, day: 21)))
        #expect(snapshot.week.comparisonPeriod.end == (try FinancialDate(year: 2026, month: 9, day: 17)))
        #expect(snapshot.week.total?.value == ExactRational(try ExactDecimal("50")))
        #expect(snapshot.week.previousTotal == nil)
        #expect(snapshot.week.change == nil)
        #expect(snapshot.capital.assetTotal == (try Money("950", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("0", currency: .eur)))
        #expect(snapshot.capital.netWorth == (try Money("950", currency: .eur)))
        #expect(snapshot.capital.monthChange == nil)
        #expect(snapshot.capital.monthly.last?.date == fixture.today)
        #expect(snapshot.capital.monthly.last?.netWorth == snapshot.capital.netWorth)
        #expect(snapshot.upcoming.isEmpty)
    }

    @Test func comparableSpendingRestoresTheWeekChange() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["20", "30"], firstDate: fixture.today.adding(days: -7))
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur,
            valuationInstant: fixture.instant, timeZone: .gmt)
        let week = try NativeOverviewProjection.calculate(read: read, query: query).week
        #expect(week.previousTotal?.value == ExactRational(try ExactDecimal("20")))
        #expect(week.total?.value == ExactRational(try ExactDecimal("30")))
        #expect(week.change?.value == ExactRational(try ExactDecimal("10")))
    }

    @Test(arguments: [5, 6]) func chartGroupsOnlyMultipleRemainingCategories(count: Int) throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: Array(repeating: "1", count: count))
        let report = try #require(
            NativeFinancialReport.calculate(
                read: read, query: .init(period: fixture.period), cutoff: fixture.today,
                reportingCurrency: .eur
            ).value)
        let all = try NativeOverviewProjection.categories(report: report, book: read.ledger)
        let chart = try NativeOverviewProjection.chartCategories(all)
        #expect(chart.count == 5)
        #expect(chart.filter(\.isOther).count == (count == 6 ? 1 : 0))
        #expect(Set(chart.flatMap(\.eventIDs)) == Set(all.flatMap(\.eventIDs)))
        #expect(try chart.compactMap(\.percent).reduce(ExactDecimal.zero) { try $0.adding($1) } == ExactDecimal("100"))
    }

    @Test func categoriesAllocateExactSharesAndPreserveSources() throws {
        let fixture = try OverviewProjectionFixture()
        let read = try fixture.read(expenses: ["1", "1", "1"])
        let report = try #require(
            NativeFinancialReport.calculate(
                read: read, query: .init(period: fixture.period), cutoff: fixture.today,
                reportingCurrency: .eur
            ).value)
        let categories = try NativeOverviewProjection.categories(report: report, book: read.ledger)
        #expect(categories.count == 3)
        #expect(categories.compactMap(\.compactPercent).map(\.canonicalString).sorted() == ["33", "33", "34"])
        #expect(categories.compactMap(\.percent).map(\.canonicalString).sorted() == ["33.33", "33.33", "33.34"])
        #expect(Set(categories.flatMap(\.eventIDs)) == Set(read.ledger.events.map(\.id)))
    }
}

struct OverviewProjectionFixture {
    let space = SpaceID()
    let instant = Date(timeIntervalSince1970: 1_790_208_000)
    let today: FinancialDate
    let period: FinancialDateRange
    let account: Account
    let unit: AccountUnit
    let metadata: RecordMetadata
    init() throws {
        today = try FinancialDate(year: 2026, month: 9, day: 24)
        period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 9, day: 1), end: FinancialDate(year: 2026, month: 9, day: 30))
        metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        account = try Account(metadata: metadata, name: "Bank", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
    }
    func read(expenses: [String], firstDate: FinancialDate? = nil) throws -> FinancialEngineRead {
        let categories = try expenses.indices.map {
            try VeyrandiCore.Category(
                metadata: metadata, name: "Category \($0)", applicability: .expense,
                color: .housing)
        }
        let events = try expenses.enumerated().map { index, amount in
            let component = try EventComponent(
                metadata: metadata, purpose: .expense, amount: Money(amount, currency: .eur))
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            let split = try ClassificationSplit(
                metadata: metadata, component: reference, amount: component.amount,
                category: .init(spaceID: space, id: categories[index].id))
            let movement = try AccountMovement(
                metadata: metadata, component: reference, unit: unit, amount: component.amount.negated())
            return try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: index == 0 ? firstDate ?? today : today, recordedAt: instant),
                content: .init(components: [component], movements: [movement], classifications: [split]))
        }
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("1000", currency: .eur), date: period.start)
        return try read(
            book: LedgerBook(
                spaceID: space, accounts: [account], units: [unit], openings: [opening], events: events,
                catalog: .init(categories: categories)))
    }
    func read(book: LedgerBook) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: space, principal: EntityID<LocalIdentity>(), storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
    }
}
