import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeStoryAvailabilityTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test func monthsAreValidOnlyForARealMonth() throws {
        let month = try #require(NativeStoryMonth.ifValid(year: 2026, month: 9))
        #expect(month == (try NativeStoryMonth(year: 2026, month: 9)))
        #expect(NativeStoryMonth.ifValid(year: 2026, month: 13) == nil)
        #expect(NativeStoryMonth.ifValid(year: 0, month: 1) == nil)
    }

    @Test func neighbouringMonthsStopAtTheCalendarEnds() throws {
        let january = try NativeStoryMonth(year: 2026, month: 1)
        #expect(january.previousIfAvailable == (try NativeStoryMonth(year: 2025, month: 12)))
        #expect(january.adjacentIfAvailable(step: -1) == (try NativeStoryMonth(year: 2025, month: 12)))
        #expect(january.adjacentIfAvailable(step: 1) == (try NativeStoryMonth(year: 2026, month: 2)))
        let first = try NativeStoryMonth(year: 1, month: 1)
        #expect(first.previousIfAvailable == nil)
        #expect(first.adjacentIfAvailable(step: -1) == nil)
        let last = try NativeStoryMonth(year: 9999, month: 12)
        #expect(last.adjacentIfAvailable(step: 1) == nil)
    }

    @Test func periodAndCoverageFollowTheMonth() throws {
        let month = try NativeStoryMonth(year: 2026, month: 2)
        let period = try #require(month.periodIfAvailable)
        #expect(period.start == (try day(2026, 2, 1)))
        #expect(period.end == (try day(2026, 2, 28)))
        let covered = try #require(month.coveredPeriodIfAvailable(today: day(2026, 2, 10)))
        #expect(covered.end == (try day(2026, 2, 10)))
        #expect(month.isCompleteIfAvailable(today: try day(2026, 3, 1)))
        #expect(!month.isCompleteIfAvailable(today: try day(2026, 2, 28)))
    }

    @Test func storyAndReportAreAvailableForSyntheticBooks() throws {
        let fixture = try NativeStoryFixture()
        let today = try day(2026, 10, 3)
        let period = try FinancialDateRange(start: day(2026, 9, 1), end: day(2026, 9, 30))
        let report = try #require(
            NativeFinancialReport.calculateIfAvailable(
                read: fixture.base.read(fixture.book), period: period, cutoff: today, reportingCurrency: .eur,
                rates: []))
        let story = try #require(NativeMonthStoryCalculation.makeIfAvailable(report: report, today: today))
        #expect(story.isComplete)
        #expect(story.spendingRecords == 3)
    }
}
