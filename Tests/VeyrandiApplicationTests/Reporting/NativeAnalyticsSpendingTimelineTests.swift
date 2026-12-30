import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalyticsSpendingTimelineTests {
    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    private func rational(_ text: String) throws -> ExactRational {
        try ExactRational(ExactDecimal(text))
    }

    private func twoMonths() throws -> NativeAnalyticsLedger {
        var ledger = try NativeAnalyticsLedger()
        try ledger.expense("40", on: day(8, 3), category: ledger.travel)
        try ledger.expense("20", on: day(8, 10), category: ledger.food)
        try ledger.expense("70", on: day(8, 25), category: ledger.food)
        try ledger.expense("10", on: day(9, 8), category: ledger.food)
        try ledger.expense("60", on: day(9, 16), category: ledger.travel)
        return ledger
    }

    private func timeline(
        _ ledger: NativeAnalyticsLedger, _ range: NativeAnalyticsRange = .month, today: FinancialDate,
        currency: Currency = .eur, filter: NativeAnalyticsFilter = .init()
    ) throws -> NativeAnalyticsSpendingTimeline {
        try NativeAnalyticsProjection.calculate(
            ledger.input(range, today: today, currency: currency, filter: filter)
        ).timeline
    }

    @Test func thePeriodIsComparedWithTheSameDaysOfTheEarlierMonth() throws {
        let ledger = try twoMonths()
        let timeline = try timeline(ledger, today: day(9, 22))
        #expect(timeline.isInProgress)
        let all = try timeline.standing()
        #expect(all.current.period == (try FinancialDateRange(start: day(9, 1), end: day(9, 22))))
        #expect(all.earlier?.period == (try FinancialDateRange(start: day(8, 1), end: day(8, 22))))
        #expect(all.current.amount?.value == (try rational("70")))
        #expect(all.earlier?.amount?.value == (try rational("60")))
        #expect(all.change?.value == (try rational("10")))
        #expect(try timeline.standing(of: [ledger.food.id]).change?.value == rational("-10"))
        #expect(try timeline.standing(of: [ledger.travel.id]).change?.value == rational("20"))
        #expect(try timeline.earlier?.sum().amount?.value == rational("130"))
    }

    @Test func anEarlierDayGivesBothTotalsUpToThatDay() throws {
        let timeline = try timeline(twoMonths(), today: day(9, 22))
        let tenth = try timeline.standing(through: 9)
        #expect(tenth.current.period.end == (try day(9, 10)))
        #expect(tenth.earlier?.period.end == (try day(8, 10)))
        #expect(tenth.current.amount?.value == (try rational("10")))
        #expect(tenth.earlier?.amount?.value == (try rational("60")))
        #expect(tenth.change?.value == (try rational("-50")))
        #expect(try timeline.standing(through: 500) == timeline.standing())
    }

    @Test func theTrailsAddUpToTheTotalsOfTheReport() throws {
        let ledger = try twoMonths()
        let report = try NativeAnalyticsProjection.calculate(ledger.input(.month, today: day(9, 22)))
        #expect(try report.timeline.standing().current.amount == report.expense)
        for category in report.categories {
            #expect(try report.timeline.standing(of: [category.categoryID]).current.amount == category.amount)
        }
    }

    @Test func aCategoryThatStoppedKeepsItsChange() throws {
        var ledger = try NativeAnalyticsLedger()
        try ledger.expense("40", on: day(8, 3), category: ledger.travel)
        try ledger.expense("20", on: day(8, 30), category: ledger.food)
        try ledger.expense("10", on: day(9, 8), category: ledger.food)
        let timeline = try timeline(ledger, today: day(9, 22))
        #expect(timeline.stopped.map(\.name) == ["Travel"])
        #expect(try timeline.standing(of: [ledger.travel.id]).current.amount?.value == rational("0"))
        #expect(try timeline.standing(of: [ledger.travel.id]).change?.value == rational("-40"))
        #expect(try timeline.standing(of: [ledger.food.id]).change?.value == rational("10"))
        #expect(try timeline.standing().change?.value == rational("-30"))
    }

    @Test func aLongMonthIsComparedWithTheWholeShortMonthBeforeIt() throws {
        var ledger = try NativeAnalyticsLedger()
        try ledger.expense("5", on: day(2, 28), category: ledger.food)
        try ledger.expense("8", on: day(3, 31), category: ledger.food)
        let standing = try timeline(ledger, today: day(3, 31)).standing()
        #expect(standing.earlier?.period == (try FinancialDateRange(start: day(2, 1), end: day(2, 28))))
        #expect(standing.change?.value == (try rational("3")))
    }

    @Test func aWeekIsComparedWithTheSameWeekdaysOfTheWeekBeforeIt() throws {
        var ledger = try NativeAnalyticsLedger()
        try ledger.expense("5", on: day(9, 14), category: ledger.food)
        try ledger.expense("9", on: day(9, 17), category: ledger.food)
        try ledger.expense("7", on: day(9, 22), category: ledger.food)
        let standing = try timeline(ledger, .week, today: day(9, 22)).standing()
        #expect(standing.earlier?.period == (try FinancialDateRange(start: day(9, 14), end: day(9, 15))))
        #expect(standing.change?.value == (try rational("2")))
    }

    @Test func noComparableSpendingGivesNoComparison() throws {
        var ledger = try NativeAnalyticsLedger()
        try ledger.expense("70", on: day(8, 25), category: ledger.food)
        try ledger.expense("10", on: day(9, 8), category: ledger.food)
        let late = try timeline(ledger, today: day(9, 22))
        #expect(late.earlier == nil)
        #expect(try late.standing().change == nil)
        var filter = NativeAnalyticsFilter()
        filter.period = try .init(start: day(9, 5), end: day(9, 12))
        let chosen = try timeline(twoMonths(), today: day(9, 22), filter: filter)
        #expect(chosen.period == filter.period && !chosen.isInProgress)
        #expect(chosen.earlier == nil)
        #expect(try chosen.standing().current.amount?.value == rational("10"))
    }

    @Test func aFuturePeriodHasNoComparison() throws {
        let input = try twoMonths().input(.month, today: day(9, 22), containing: day(10, 5))
        #expect(try NativeAnalyticsProjection.calculate(input).timeline.earlier == nil)
    }

    @Test func anAccountFilterSelectsTheRecordsOfBothPeriods() throws {
        var ledger = try twoMonths()
        try ledger.expense("3", on: day(8, 4), category: ledger.food, unit: ledger.fixture.destinationUnit)
        try ledger.expense("8", on: day(9, 4), category: ledger.food, unit: ledger.fixture.destinationUnit)
        var filter = NativeAnalyticsFilter()
        filter.account = ledger.fixture.destination.id
        let standing = try timeline(ledger, today: day(9, 22), filter: filter).standing()
        #expect(standing.current.amount?.value == (try rational("8")))
        #expect(standing.earlier?.amount?.value == (try rational("3")))
    }

    @Test func theFilterSelectsTheRecordsOfBothPeriods() throws {
        let ledger = try twoMonths()
        var filter = NativeAnalyticsFilter()
        filter.category = ledger.food.id
        let standing = try timeline(ledger, today: day(9, 22), filter: filter).standing()
        #expect(standing.current.amount?.value == (try rational("10")))
        #expect(standing.earlier?.amount?.value == (try rational("20")))
    }

    @Test func aRefundLowersTheTotalOnItsDay() throws {
        var ledger = try twoMonths()
        try ledger.refund("4", on: day(9, 10), category: ledger.food)
        let food = try timeline(ledger, today: day(9, 22)).standing(of: [ledger.food.id]).current
        #expect(food.days.map(\.amount.value) == [try rational("10"), try rational("-4")])
        #expect(food.amount?.value == (try rational("6")))
    }

    @Test func anAmountWithNoRateGivesNoTotalAndNoChange() throws {
        let standing = try timeline(twoMonths(), today: day(9, 22), currency: .usd).standing()
        #expect(standing.current.amount == nil)
        #expect(standing.earlier?.amount == nil)
        #expect(standing.change == nil)
        #expect(standing.missingRates == [.eur])
    }

    @Test func theLinesPutEachDayOfACategoryAtItsOffset() throws {
        let ledger = try twoMonths()
        let current = try timeline(ledger, today: day(9, 22)).current
        #expect(current.span == 22)
        let lines = try #require(current.lines(over: 40, none: ExactRational.zero) { $0.amount.value })
        let food = try #require(lines[ledger.food.id]), travel = try #require(lines[ledger.travel.id])
        #expect(food.count == 22 && travel.count == 22)
        #expect(try food[7] == rational("10"))
        #expect(try travel[15] == rational("60"))
        #expect(food.enumerated().filter { $0.element != .zero }.map(\.offset) == [7])
        #expect(travel.enumerated().filter { $0.element != .zero }.map(\.offset) == [15])
    }

    @Test func aShortLineStopsAtItsLimitAndAMissingValueGivesNoLines() throws {
        let ledger = try twoMonths()
        let current = try timeline(ledger, today: day(9, 22)).current
        let short = try #require(current.lines(over: 10, none: ExactRational.zero) { $0.amount.value })
        #expect(short[ledger.food.id]?.count == 10)
        #expect(short[ledger.travel.id] == [ExactRational](repeating: .zero, count: 10))
        #expect(current.lines(over: 40, none: ExactRational.zero) { _ in nil } == nil)
    }

    @Test func aConvertedTotalMarksTheChangeAsEstimated() throws {
        let exact = try timeline(twoMonths(), today: day(9, 22)).standing()
        #expect(!exact.changeEstimated)
        #expect(exact.missingRates.isEmpty)
        let converted = try timeline(twoMonths(), today: day(9, 22), currency: .usd).standing()
        #expect(converted.changeEstimated)
        #expect(converted.current.isEstimated)
    }

    @Test func theLifeTimeOfASumJoinsTheDaysAndCountsNoIncome() throws {
        let sum = try timeline(twoMonths(), today: day(9, 22)).standing().current
        #expect(sum.life.parts == sum.days.flatMap(\.life.parts))
        #expect(sum.life.incomeComplete)
        #expect(sum.life.expenseComplete == sum.days.allSatisfy(\.life.expenseComplete))
    }
}
