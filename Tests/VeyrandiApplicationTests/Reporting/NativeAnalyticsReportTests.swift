import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalyticsScopeTests {
    private func day(_ month: Int, _ day: Int, year: Int = 2026) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test func monthCoversTheWholeMonthAndIsInProgressUntilItsLastDay() throws {
        let scope = try NativeAnalyticsScope(range: .month, containing: day(9, 22), firstWeekday: 1)
        #expect(scope.period == (try FinancialDateRange(start: day(9, 1), end: day(9, 30))))
        #expect(scope.status(today: try day(9, 22)) == .inProgress)
        #expect(scope.status(today: try day(10, 1)) == .ended)
        #expect(scope.status(today: try day(8, 31)) == .upcoming)
        #expect(try scope.covered(today: day(9, 22)) == .init(start: day(9, 1), end: day(9, 22)))
        #expect(try scope.covered(today: day(10, 5)) == scope.period)
    }

    @Test func weekFollowsTheWeekStartPreference() throws {
        let monday = try NativeAnalyticsScope(range: .week, containing: day(9, 22), firstWeekday: 1)
        #expect(monday.period == (try FinancialDateRange(start: day(9, 21), end: day(9, 27))))
        let sunday = try NativeAnalyticsScope(range: .week, containing: day(9, 22), firstWeekday: 7)
        #expect(sunday.period == (try FinancialDateRange(start: day(9, 20), end: day(9, 26))))
    }

    @Test func steppingMovesByOneWholePeriodAcrossBoundaries() throws {
        let january = try NativeAnalyticsScope(range: .month, containing: day(1, 15), firstWeekday: 1)
        #expect(
            try january.stepped(by: -1).period == .init(start: day(12, 1, year: 2025), end: day(12, 31, year: 2025)))
        let leap = try NativeAnalyticsScope(range: .month, containing: day(2, 3, year: 2028), firstWeekday: 1)
        #expect(leap.period.end == (try day(2, 29, year: 2028)))
        let year = try NativeAnalyticsScope(range: .year, containing: day(9, 22), firstWeekday: 1)
        #expect(try year.stepped(by: 1).period == .init(start: day(1, 1, year: 2027), end: day(12, 31, year: 2027)))
        let week = try NativeAnalyticsScope(range: .week, containing: day(9, 22), firstWeekday: 1)
        #expect(try week.stepped(by: 1).period.start == day(9, 28))
    }

    @Test func chartDrawsTheWeekOrTheMonthAndAYearDrawsTheMonthToDate() throws {
        let today = try day(9, 22)
        let week = try NativeAnalyticsScope(range: .week, containing: today, firstWeekday: 1)
        #expect(try week.chartPeriod(today: today) == week.period)
        let month = try NativeAnalyticsScope(range: .month, containing: today, firstWeekday: 1)
        #expect(try month.chartPeriod(today: today) == month.period)
        let year = try NativeAnalyticsScope(range: .year, containing: today, firstWeekday: 1)
        #expect(try year.chartPeriod(today: today) == month.period)
        let past = try NativeAnalyticsScope(range: .year, containing: day(3, 1, year: 2025), firstWeekday: 1)
        #expect(
            try past.chartPeriod(today: today) == .init(start: day(12, 1, year: 2025), end: day(12, 31, year: 2025)))
    }

    @Test func stepperStopsAtTheDataBounds() throws {
        let today = try day(9, 22)
        let bounds = NativeAnalyticsBounds(earliest: try day(7, 10), latest: today)
        let july = try NativeAnalyticsScope(range: .month, containing: day(7, 31), firstWeekday: 1)
        #expect(!bounds.canStepBack(from: july))
        #expect(bounds.canStepForward(from: july))
        let september = try NativeAnalyticsScope(range: .month, containing: today, firstWeekday: 1)
        #expect(bounds.canStepBack(from: september))
        #expect(!bounds.canStepForward(from: september))
        let future = NativeAnalyticsBounds(earliest: try day(7, 10), latest: try day(10, 2))
        #expect(future.canStepForward(from: september))
        let empty = NativeAnalyticsBounds(earliest: nil, latest: today)
        #expect(!empty.canStepBack(from: september))
    }

    @Test func periodMenuReachesEveryPeriodInsideTheBoundsNewestFirst() throws {
        let today = try day(9, 22)
        let bounds = NativeAnalyticsBounds(earliest: try day(7, 10), latest: today)
        let months = try bounds.scopes(range: .month, firstWeekday: 1).map(\.period.start)
        #expect(months == [try day(9, 1), try day(8, 1), try day(7, 1)])
    }
}

struct NativeAnalyticsReportTests {
    private struct Ledger {
        let fixture: NativeEntryFixture
        let food: VeyrandiCore.Category
        let travel: VeyrandiCore.Category
        var book: LedgerBook

        init() throws {
            fixture = try NativeEntryFixture()
            let metadata = fixture.source.metadata
            food = try .init(metadata: metadata, name: "Food", color: .housing)
            travel = try .init(metadata: metadata, name: "Travel", color: .housing)
            var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            book = try book.applying(
                fixture.command("categories", [.category(food), .category(travel)]), at: fixture.instant
            ).book
            self.book = book
        }

        mutating func expense(
            _ amount: String, on date: FinancialDate, category: VeyrandiCore.Category,
            currency: Currency = .eur, kind: NativeEntryKind = .expense, unit: AccountUnit? = nil,
            origin: LedgerEventOrigin? = nil
        ) throws {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: date, kind: kind)
            draft.origin = origin
            draft.source = .init(spaceID: fixture.space, id: (unit ?? fixture.sourceUnit).id)
            if kind == .expense { draft.category = .init(spaceID: fixture.space, id: category.id) }
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: currency)), read: fixture.read(book),
                deviceID: fixture.device, instant: fixture.instant)
            book = try book.applying(prepared.command, at: fixture.instant).book
        }

        func input(
            _ range: NativeAnalyticsRange, today: FinancialDate, currency: Currency = .eur,
            filter: NativeAnalyticsFilter = .init(), includesImported: Bool = true
        ) throws -> NativeAnalyticsInput {
            try .init(
                read: fixture.read(book),
                scope: .init(range: range, containing: today, firstWeekday: 1), today: today,
                reportingCurrency: currency, filter: filter, includesImported: includesImported)
        }
    }

    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    private func rational(_ text: String) throws -> ExactRational {
        try ExactRational(ExactDecimal(text))
    }

    private func twoWeeks() throws -> Ledger {
        var ledger = try Ledger()
        try ledger.expense("10", on: day(9, 8), category: ledger.food)
        try ledger.expense("20", on: day(9, 9), category: ledger.travel)
        try ledger.expense("15", on: day(9, 15), category: ledger.food)
        try ledger.expense("60", on: day(9, 16), category: ledger.travel)
        try ledger.expense("99", on: day(9, 21), category: ledger.food)
        return ledger
    }

    @Test func leadCarriesExactExpenseAndAllCategoriesOfTheCoveredScope() throws {
        let ledger = try twoWeeks()
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        #expect(report.covered == (try FinancialDateRange(start: day(9, 1), end: day(9, 22))))
        #expect(report.expense?.value == (try rational("204")))
        #expect(report.categories.map(\.name) == ["Food", "Travel"])
        #expect(report.categories.map(\.amount.value) == [try rational("124"), try rational("80")])
    }

    @Test func filteredChartAndPeriodRowsUseTheSameRecordsAndAmounts() throws {
        var ledger = try twoWeeks()
        try ledger.expense("200", on: day(9, 9), category: ledger.food, kind: .income)
        let scope = try ledger.input(.month, today: day(9, 22))
        let whole = try NativeAnalyticsProjection.calculate(scope)
        let date = try day(9, 9)
        let incomeDay = try #require(whole.days.first { $0.date == date })
        #expect(whole.incomeEvents.count == 1)
        #expect(Set(whole.incomeEvents).isSubset(of: Set(incomeDay.eventIDs)))
        var filter = NativeAnalyticsFilter()
        filter.category = ledger.food.id
        let selected = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22), filter: filter))
        #expect(selected.days.count == 22)
        #expect(selected.incomeEvents.isEmpty)
        #expect(selected.expense?.value == (try rational("124")))
        #expect(Set(selected.days.flatMap(\.eventIDs)) == Set(selected.rows.flatMap(\.events)))
        #expect(Set(selected.days.flatMap(\.eventIDs)) == Set(selected.categories.flatMap(\.eventIDs)))
        #expect(
            selected.days.filter { !$0.eventIDs.isEmpty }.map(\.date) == [
                try day(9, 8), try day(9, 15), try day(9, 21),
            ])
    }

    @Test func weekOverWeekComparesTheLastTwoCompleteWeeksOfTheScope() throws {
        let ledger = try twoWeeks()
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        let comparison = try #require(report.comparison)
        #expect(comparison.first == (try FinancialDateRange(start: day(9, 7), end: day(9, 13))))
        #expect(comparison.second == (try FinancialDateRange(start: day(9, 14), end: day(9, 20))))
        #expect(comparison.firstTotal.value == (try rational("30")))
        #expect(comparison.secondTotal.value == (try rational("75")))
        #expect(comparison.change.value == (try rational("45")))
        #expect(comparison.contributions.map(\.name) == ["Travel", "Food"])
        #expect(comparison.contributions.map(\.change.value) == [try rational("40"), try rational("5")])
        #expect(comparison.contributions[0].first.value == (try rational("20")))
        #expect(comparison.contributions[0].second.value == (try rational("60")))
        #expect(comparison.contributions[0].events.count == 2)
    }

    @Test func analyticsWithoutImportedHistoryEqualAnalyticsOfTheBookWithoutTheImport() throws {
        let base = try twoWeeks()
        var history = base
        let origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Card 2026", quote: nil, inferred: []))
        try history.expense("50", on: day(9, 10), category: history.food, origin: origin)
        try history.expense("30", on: day(9, 16), category: history.travel, origin: origin)
        let today = try day(9, 22)
        let expected = try NativeAnalyticsProjection.calculate(base.input(.month, today: today))
        let excluded = try NativeAnalyticsProjection.calculate(
            history.input(.month, today: today, includesImported: false))
        #expect(excluded == expected)
        let included = try NativeAnalyticsProjection.calculate(history.input(.month, today: today))
        #expect(included.expense?.value == (try rational("284")))
        var filter = NativeAnalyticsFilter()
        filter.category = history.food.id
        let food = try NativeAnalyticsProjection.calculate(
            history.input(.month, today: today, filter: filter, includesImported: false))
        #expect(food.expense?.value == (try rational("124")))
        let input = try history.input(.month, today: today, includesImported: false)
        let answer = try NativeAnalyticsResult(input: input, instant: history.fixture.instant)
        #expect(answer.holdsImportedHistory)
        #expect(!answer.input.includesImported)
        #expect(answer.report == expected)
        #expect(try answer.filtered(by: filter) == food)
    }

    @Test func aPlacesFailureDoesNotReplaceSpendingOrSwallowCancellation() throws {
        let ledger = try twoWeeks()
        let input = try ledger.input(.month, today: day(9, 22))
        let answer = try NativeAnalyticsResult(input: input, instant: ledger.fixture.instant) { _, _ in
            throw DomainValidationError.invalidState("places report")
        }
        #expect(answer.input == input)
        #expect(answer.places == nil)
        #expect(answer.report.expense?.value == (try rational("204")))
        #expect(throws: CancellationError.self) {
            try NativeAnalyticsResult(input: input, instant: ledger.fixture.instant) { _, _ in
                throw CancellationError()
            }
        }
    }

    @Test func chartWithoutImportedHistoryEqualsTheChartOfTheBookWithoutTheImport() throws {
        let base = try twoWeeks()
        var history = base
        let origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Card 2026", quote: nil, inferred: []))
        try history.expense("50", on: day(9, 10), category: history.food, origin: origin)
        try history.expense("30", on: day(9, 21), category: history.travel, origin: origin)
        let today = try day(9, 22)
        func chart(_ ledger: Ledger, includesImported: Bool) throws -> NativeOverviewSnapshot {
            let input = try ledger.input(.month, today: today, includesImported: includesImported)
            let query = try NativeOverviewQuery(
                period: input.scope.chartPeriod(today: today), today: today, reportingCurrency: .eur,
                valuationInstant: Date(timeIntervalSinceReferenceDate: 0), timeZone: .gmt,
                includesImported: includesImported)
            return try NativeOverviewProjection.calculate(read: input.read, query: query)
        }
        let excluded = try chart(history, includesImported: false)
        let expected = try chart(base, includesImported: false)
        #expect(excluded.days == expected.days)
        #expect(excluded.categories == expected.categories)
        #expect(excluded.week == expected.week)
        #expect(excluded.report.value?.totals == expected.report.value?.totals)
        #expect(excluded.report.value?.holdsImported == false)
        let included = try chart(history, includesImported: true)
        #expect(included.days != expected.days)
        #expect(included.week != expected.week)
        #expect(included.report.value?.holdsImported == true)
        #expect(included.days.filter(\.holdsImported).map(\.date) == [try day(9, 10), try day(9, 21)])
        #expect(try NativeAnalyticsProjection.calculate(history.input(.month, today: today)).holdsImported)
        #expect(
            try !NativeAnalyticsProjection.calculate(history.input(.month, today: today, includesImported: false))
                .holdsImported)
    }

    @Test func weekViewHasNoComparison() throws {
        let ledger = try twoWeeks()
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.week, today: day(9, 22)))
        #expect(report.comparison == nil)
    }

    @Test func aWeekWithoutRecordsGivesNoComparison() throws {
        var ledger = try Ledger()
        try ledger.expense("15", on: day(9, 15), category: ledger.food)
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        #expect(report.comparison == nil)
    }

    @Test func aMissingRateGivesNoComparisonAndNoInventedTotal() throws {
        let ledger = try twoWeeks()
        let report = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), currency: .usd))
        #expect(report.comparison == nil)
        #expect(report.expense == nil)
        #expect(!report.gaps.isEmpty)
        #expect(report.missingRateRows.count == 5)
        #expect(report.missingRateRows.allSatisfy { $0.expense && $0.original.currency == .eur })
        #expect(report.missingRateRows.filter { $0.category?.id == ledger.food.id }.count == 3)
        #expect(!report.hasUndatedRecords)
    }

    @Test func periodRowsAreWeeksInAMonthAndDaysInAWeek() throws {
        let ledger = try twoWeeks()
        let month = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        #expect(month.rowsAreDays == false)
        #expect(month.rows.map(\.period.start) == [try day(9, 21), try day(9, 14), try day(9, 7), try day(9, 1)])
        #expect(month.rows[0].period.end == (try day(9, 22)))
        #expect(month.rows[1].expense?.value == (try rational("75")))
        #expect(month.rows[1].events.count == 2)
        let week = try NativeAnalyticsProjection.calculate(ledger.input(.week, today: day(9, 22)))
        #expect(week.rowsAreDays)
        #expect(week.rows.map(\.period.start) == [try day(9, 22), try day(9, 21)])
    }

    @Test func filtersNarrowTheReportAndKeepAccountRows() throws {
        let ledger = try twoWeeks()
        var filter = NativeAnalyticsFilter()
        filter.category = ledger.travel.id
        let filtered = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), filter: filter))
        #expect(filtered.expense?.value == (try rational("80")))
        #expect(filtered.categories.map(\.name) == ["Travel"])
        #expect(filtered.accounts.map(\.accountID) == [ledger.fixture.source.id])
        #expect(filtered.accounts.first?.expense?.value == (try rational("80")))

        var other = NativeAnalyticsFilter()
        other.account = ledger.fixture.destination.id
        let empty = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), filter: other))
        #expect(empty.expense?.value == .zero)
        #expect(empty.categories.isEmpty)

        var custom = NativeAnalyticsFilter()
        custom.period = try .init(start: day(9, 14), end: day(9, 20))
        let ranged = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), filter: custom))
        #expect(ranged.covered == custom.period)
        #expect(ranged.expense?.value == (try rational("75")))
    }

    @Test func theWeekComparisonFollowsTheCategoryFilterAndACustomPeriodHasNone() throws {
        let ledger = try twoWeeks()
        var filter = NativeAnalyticsFilter()
        filter.category = ledger.travel.id
        let filtered = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), filter: filter))
        let comparison = try #require(filtered.comparison)
        #expect(comparison.firstTotal.value == (try rational("20")))
        #expect(comparison.secondTotal.value == (try rational("60")))
        #expect(comparison.change.value == (try rational("40")))
        #expect(comparison.contributions.map(\.name) == ["Travel"])

        var custom = NativeAnalyticsFilter()
        custom.period = try .init(start: day(9, 1), end: day(9, 7))
        let ranged = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), filter: custom))
        #expect(ranged.comparison == nil, "The weeks of the scope lie outside a custom period.")
    }

    @Test func anUpcomingPeriodShowsItsFutureDatedRecordsAndNoComparison() throws {
        var ledger = try Ledger()
        try ledger.expense("7", on: day(10, 5), category: ledger.food)
        let today = try day(9, 22)
        let report = try NativeAnalyticsProjection.calculate(
            .init(
                read: ledger.fixture.read(ledger.book),
                scope: .init(range: .month, containing: day(10, 5), firstWeekday: 1), today: today,
                reportingCurrency: .eur))
        #expect(report.expense?.value == (try rational("7")))
        #expect(report.categories.map(\.name) == ["Food"])
        #expect(report.comparison == nil)
    }

    @Test func anAccountWithoutAnAcceptedRateHasNoFigure() throws {
        let ledger = try twoWeeks()
        let report = try NativeAnalyticsProjection.calculate(
            ledger.input(.month, today: day(9, 22), currency: .usd))
        #expect(!report.accounts.isEmpty)
        #expect(report.accounts.allSatisfy { $0.expense == nil })
    }

    @Test func theWeekThatEndsTodayIsNotComplete() throws {
        let ledger = try twoWeeks()
        let sunday = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 20)))
        #expect(sunday.comparison == nil)
        let later = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 21)))
        #expect(later.comparison?.second == (try FinancialDateRange(start: day(9, 14), end: day(9, 20))))
    }

    @Test func aConvertedIncomeDoesNotMarkAnExactExpense() throws {
        var ledger = try Ledger()
        try ledger.expense("10", on: day(9, 8), category: ledger.food)
        try ledger.expense("15", on: day(9, 16), category: ledger.food)
        let dollars = try AccountUnit(
            metadata: ledger.fixture.source.metadata,
            account: .init(spaceID: ledger.fixture.space, id: ledger.fixture.destination.id), currency: .usd)
        ledger.book = try ledger.book.applying(
            ledger.fixture.command("dollars", [.unit(dollars)]), at: ledger.fixture.instant
        ).book
        try ledger.expense("100", on: day(9, 15), category: ledger.food, currency: .usd, kind: .income, unit: dollars)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(
                source: "Manual", date: day(9, 1), observedAt: ledger.fixture.instant, manualOverride: true))
        func calculate(_ ledger: Ledger) throws -> NativeAnalyticsReport {
            try NativeAnalyticsProjection.calculate(
                .init(
                    read: ledger.fixture.read(ledger.book),
                    scope: .init(range: .month, containing: day(9, 22), firstWeekday: 1), today: day(9, 22),
                    reportingCurrency: .eur, rates: [rate]))
        }
        let report = try calculate(ledger)
        #expect(report.estimate == .init(income: true, expense: false, difference: true))
        let incomeWeek = try #require(report.rows.first { $0.period.contains(try day(9, 15)) })
        let expenseWeek = try #require(report.rows.first { $0.period.contains(try day(9, 8)) })
        #expect(incomeWeek.estimate == .init(income: true, expense: false, difference: true))
        #expect(expenseWeek.estimate == .init(income: false, expense: false, difference: false))
        #expect(try #require(report.accounts.first).isEstimated == false)
        let exact = try #require(report.comparison)
        #expect(!exact.estimates.previous)
        #expect(!exact.estimates.current)
        #expect(!exact.estimates.change)

        try ledger.expense("1", on: day(9, 9), category: ledger.food, currency: .usd, unit: dollars)
        let mixed = try #require(try calculate(ledger).comparison)
        #expect(mixed.estimates.previous)
        #expect(!mixed.estimates.current)
        #expect(mixed.estimates.change)
        #expect(try #require(mixed.contributions.first).estimates == mixed.estimates)
    }

    @Test func boundsComeFromTheEarliestAndLatestRecords() throws {
        var ledger = try Ledger()
        try ledger.expense("1", on: day(9, 5), category: ledger.food)
        let today = try day(9, 22)
        let bounds = try NativeAnalyticsBounds(read: ledger.fixture.read(ledger.book), today: today)
        #expect(try #require(bounds.earliest) <= day(9, 5))
        #expect(bounds.latest >= today)
    }

    private func payPerHour(_ rate: String) throws -> NativeLifeTime {
        try #require(NativeLifeTime(settings: .init(payPerHour: Money(rate, currency: .eur)), jobs: [], rates: nil))
    }

    @Test func aCategoryInTheLifeTimeUnitShowsFifteenWorkDays() throws {
        var ledger = try Ledger()
        try ledger.expense("2400", on: day(9, 8), category: ledger.food)
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        let flow = try #require(try payPerHour("20").expense(report.life))
        let value = try #require(NativeLifeTimeValue.shown(flow.categories[ledger.food.id]))
        #expect(value.unit == .days)
        #expect(value.number == (try ExactDecimal("15")))
    }

    @Test func aCategoryAcrossAPayChangeUsesThePayOfEachDate() throws {
        var ledger = try Ledger()
        try ledger.expense("120", on: day(9, 8), category: ledger.food)
        try ledger.expense("120", on: day(9, 15), category: ledger.food)
        let low = try PayDefinition(basis: .hourly(Money("10", currency: .eur)), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(Money("20", currency: .eur)), adjustments: PayAdjustments())
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try day(9, 1), definition: low),
                NativeJobTerms(starts: try day(9, 10), definition: high),
            ], createdAt: ledger.fixture.instant)
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        let flow = try #require(time.expense(report.life))
        #expect(flow.categories[ledger.food.id] == (try rational("18")))
        #expect(flow.expense == (try rational("18")))
        let value = try #require(NativeLifeTimeValue.shown(flow.expense))
        #expect(value.unit == .hours)
        #expect(value.number == (try ExactDecimal("18")))
    }

    @Test func theCostsOfAMonthShowThirtyWorkDays() throws {
        var ledger = try Ledger()
        try ledger.expense("3000", on: day(9, 3), category: ledger.food)
        try ledger.expense("1800", on: day(9, 20), category: ledger.travel)
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 30)))
        let flow = try #require(try payPerHour("20").expense(report.life))
        let value = try #require(NativeLifeTimeValue.shown(flow.expense))
        #expect(value.unit == .days)
        #expect(value.number == (try ExactDecimal("30")))
    }
}
