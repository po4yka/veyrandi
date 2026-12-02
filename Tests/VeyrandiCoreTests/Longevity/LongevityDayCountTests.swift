import Testing
import VeyrandiCore

struct LongevityDayCountTests {
    private let start: FinancialDate
    private let count: LongevityDayCount

    init() throws {
        start = try FinancialDate(year: 2026, month: 7, day: 1)
        count = LongevityDayCount(medianYears: 40, calculated: start)
    }

    @Test func countStartsFromTheMedian() {
        #expect(count.days == 14_610)
        #expect(count.remaining(on: start) == 14_610)
    }

    @Test func countDecreasesByOneEachCalendarDay() throws {
        #expect(count.remaining(on: try start.adding(days: 1)) == 14_609)
    }

    @Test func countContinuesAcrossABirthday() throws {
        #expect(count.remaining(on: try FinancialDate(year: 2027, month: 7, day: 1)) == 14_245)
    }

    @Test func revisedEstimateRestartsTheCount() throws {
        let edit = try FinancialDate(year: 2026, month: 9, day: 3)
        let revised = LongevityDayCount(medianYears: 20, calculated: edit)
        #expect(revised.remaining(on: edit) == 7_305)
    }

    @Test func halfDayRoundsUp() {
        #expect(LongevityDayCount(medianYears: 2, calculated: start).days == 731)
        #expect(LongevityDayCount(medianYears: 3, calculated: start).days == 1_096)
    }

    @Test func exhaustedCountStaysAtZero() throws {
        #expect(count.remaining(on: try start.adding(days: 14_610)) == 0)
        #expect(count.remaining(on: try start.adding(days: 20_000)) == 0)
    }

    @Test func dateBeforeTheCalculationKeepsTheInitialCount() throws {
        #expect(count.remaining(on: try start.adding(days: -3)) == 14_610)
    }

    @Test func oneDayOfLifeIsTwentyFourWorkHours() throws {
        let hours = try ExactRational(ExactDecimal("240"))
        #expect(try LifeTimeEngine.days(hours) == ExactRational(ExactDecimal("10")))
    }
}
