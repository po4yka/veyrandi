import Testing
import VeyrandiCore

struct BudgetPeriodBoundaryTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    private func range(_ start: FinancialDate, _ end: FinancialDate) throws -> FinancialDateRange {
        try FinancialDateRange(start: start, end: end)
    }

    @Test func monthlyPeriodsReachTheLastCalendarMonth() throws {
        let window = try range(date(9999, 11, 1), date(9999, 12, 31))
        let periods = try BudgetPeriodEngine.periods(
            anchor: date(2026, 1, 1), cycle: .months(1), within: window)
        #expect(periods.map(\.start) == [try date(9999, 11, 1), try date(9999, 12, 1)])
        #expect(periods.last?.end == (try date(9999, 12, 31)))
    }

    @Test func aCycleLongerThanTheCalendarEndsOnTheLastDay() throws {
        let anchor = try date(2026, 1, 1)
        let periods = try BudgetPeriodEngine.periods(
            anchor: anchor, cycle: .years(9000), within: range(anchor, anchor))
        #expect(periods.count == 1)
        #expect(periods.first?.start == anchor)
        #expect(periods.first?.end == (try date(9999, 12, 31)))
    }

    @Test func dailyCycleClampsTheFinalPeriodAtTheLastDay() throws {
        let anchor = try date(9999, 12, 25)
        let periods = try BudgetPeriodEngine.periods(
            anchor: anchor, cycle: .days(5), within: range(anchor, date(9999, 12, 31)))
        #expect(periods.map(\.start) == [anchor, try date(9999, 12, 30)])
        #expect(periods.map(\.end) == [try date(9999, 12, 29), try date(9999, 12, 31)])
    }

    @Test func anchorOnTheFirstSupportedDayStartsTheSequence() throws {
        let anchor = try date(1, 1, 1)
        let periods = try BudgetPeriodEngine.periods(
            anchor: anchor, cycle: .months(1), within: range(anchor, date(1, 2, 15)))
        #expect(periods.map(\.start) == [anchor, try date(1, 2, 1)])
        #expect(periods.first?.end == (try date(1, 1, 31)))
    }

    @Test func aCycleSizeBeyondIntegerRangeStillThrows() throws {
        let anchor = try date(2026, 1, 1)
        #expect(throws: DomainValidationError.self) {
            try BudgetPeriodEngine.periods(anchor: anchor, cycle: .years(Int.max), within: range(anchor, anchor))
        }
    }
}
