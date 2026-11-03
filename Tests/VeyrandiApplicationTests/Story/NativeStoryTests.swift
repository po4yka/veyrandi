import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeStoryTests {
    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    private func amount(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    @Test func monthStoryTotalsTopCategoryAndWeekSums() throws {
        let fixture = try NativeStoryFixture()
        let today = try day(10, 3)
        let report = try fixture.report(from: 1, to: 30, today: today)
        let story = try NativeMonthStoryCalculation.make(report: report, today: today)
        #expect(story.isComplete)
        #expect(story.income.value == (try amount("100.25")))
        #expect(story.spending.value == (try amount("50")))
        #expect(story.incomeRecords == 1)
        #expect(story.spendingRecords == 3)
        let top = try #require(story.topCategory)
        #expect(top.name == "Transport")
        #expect(top.amount.value == (try amount("30")))
        #expect(top.compactPercent?.canonicalString == "60")
        #expect(story.categories.map(\.name) == ["Transport", "Groceries"])
        #expect(story.weeks.map(\.firstDay) == [1, 8, 15, 22, 29])
        #expect(story.weeks.map(\.lastDay) == [7, 14, 21, 28, 30])
        #expect(story.weeks.map(\.spending.value) == [.zero, .zero, .zero, try amount("50"), .zero])
        #expect(story.busiestWeek?.firstDay == 22)
    }

    @Test func monthToDateMarksLaterWeeksAsNotCovered() throws {
        let fixture = try NativeStoryFixture()
        let today = try day(9, 25)
        let report = try fixture.report(from: 1, to: 25, today: today)
        let story = try NativeMonthStoryCalculation.make(report: report, today: today)
        #expect(story.spending.value == (try amount("42.50")))
        #expect(story.weeks.map(\.lastDay) == [7, 14, 21, 25])
        #expect(story.weeks.map(\.covered) == [true, true, true, true])
    }

    @Test func calendarGroupsRecordsByFinancialDayAndFutureDaysShowNoSpending() throws {
        let fixture = try NativeStoryFixture()
        let today = try day(9, 25)
        let report = try fixture.report(from: 1, to: 30, today: today)
        let month = try NativeStoryMonth(year: 2026, month: 9)
        // 1 Sep 2026 is a Tuesday: with a Monday start one blank cell, with a Sunday start two.
        let monday = try NativeCalendarCalculation.make(report: report, month: month, today: today, firstWeekday: 2)
        let sunday = try NativeCalendarCalculation.make(report: report, month: month, today: today, firstWeekday: 1)
        #expect(monday.leadingBlanks == 1)
        #expect(sunday.leadingBlanks == 2)
        #expect(monday.days.count == 30)
        let day24 = monday.days[23]
        #expect(day24.spending?.value == (try amount("12.50")))
        #expect(day24.eventIDs.count == 2)
        #expect(monday.days[24].spending?.value == (try amount("30")))
        #expect(monday.days[10].spending?.value == .zero)
        #expect(monday.days[10].eventIDs.isEmpty)
        let future = monday.days[27]
        #expect(future.isFuture)
        #expect(future.spending == nil)
        #expect(future.eventIDs.count == 1)
    }

    @Test func financialDayFollowsTheTimeZone() throws {
        // 23:30 UTC on 24 Sep is already 25 Sep at UTC+3 and still 24 Sep at UTC-5.
        let instant = Date(timeIntervalSince1970: 1_790_292_600)
        let east = try #require(TimeZone(secondsFromGMT: 3 * 3600))
        let west = try #require(TimeZone(secondsFromGMT: -5 * 3600))
        #expect(NativeStoryMonth.financialDay(of: instant, in: east) == (try day(9, 25)))
        #expect(NativeStoryMonth.financialDay(of: instant, in: west) == (try day(9, 24)))
        #expect(NativeStoryMonth.weekday(of: try day(9, 1)) == 3)
    }

    @Test func monthPeriods() throws {
        let sep = try NativeStoryMonth(year: 2026, month: 9)
        #expect(try sep.last == day(9, 30))
        #expect(try sep.previous() == NativeStoryMonth(year: 2026, month: 8))
        #expect(try NativeStoryMonth(year: 2026, month: 12).next() == NativeStoryMonth(year: 2027, month: 1))
        #expect(try sep.isComplete(today: day(9, 30)) == false)
        #expect(try sep.isComplete(today: day(10, 1)))
        #expect(try sep.coveredPeriod(today: day(9, 12)).end == day(9, 12))
    }
}

struct NativeWhatsNewTests {
    private func decide(
        last: String?, current: String = "0.2.0", notes: Bool = true, open: Bool = false, locked: Bool = false
    ) -> NativeWhatsNewDecision {
        NativeWhatsNewPolicy.decide(
            currentVersion: current, lastSeenVersion: last, hasNotes: notes, entryOrSheetOpen: open, locked: locked)
    }

    @Test func showRule() {
        #expect(decide(last: nil) == .recordSilently)
        #expect(decide(last: "0.2.0") == .none)
        #expect(decide(last: "0.1.0") == .show)
        #expect(decide(last: "0.1.0", notes: false) == .recordSilently)
        #expect(decide(last: "0.1.0", open: true) == .deferred)
        #expect(decide(last: "0.1.0", locked: true) == .deferred)
        #expect(decide(last: "0.2.0", open: true, locked: true) == .none)
    }

    @Test func catalogListsTheCurrentVersionAndStoreKeepsNamespaces() throws {
        #expect(NativeReleaseNotes.notes(for: "0.1.0").count == 8)
        #expect(NativeReleaseNotes.notes(for: "9.9.9").isEmpty)
        let suite = "whatsnew-test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let one = NativeWhatsNewStore(defaults: defaults, namespace: UUID())
        let none = NativeWhatsNewStore(defaults: defaults)
        #expect(one.lastSeenVersion == nil)
        one.record("0.1.0")
        #expect(one.lastSeenVersion == "0.1.0")
        #expect(none.lastSeenVersion == nil)
    }
}
