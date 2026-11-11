import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeMonthStepTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try .init(year: year, month: month, day: day)
    }

    @Test func aDateRangeStepsToTheWholeNeighbouringMonth() throws {
        let start = try day(2026, 9, 24)
        let range = try FinancialDateRange(start: start, end: start)
        let next = try NativeMonthStep.step(range, by: 1)
        #expect(next == (try FinancialDateRange(start: day(2026, 10, 1), end: day(2026, 10, 31))))
        let previous = try NativeMonthStep.step(next, by: -1)
        #expect(previous == (try FinancialDateRange(start: day(2026, 9, 1), end: day(2026, 9, 30))))
        let january = try NativeMonthStep.step(
            try FinancialDateRange(start: day(2026, 12, 5), end: day(2026, 12, 9)), by: 1)
        #expect(january == (try FinancialDateRange(start: day(2027, 1, 1), end: day(2027, 1, 31))))
        let february = try NativeMonthStep.step(january, by: 1)
        #expect(february.end == (try day(2027, 2, 28)))
    }

    @Test func onlyAWholeMonthIsAMonth() throws {
        #expect(NativeMonthStep.isWholeMonth(try FinancialDateRange(start: day(2026, 2, 1), end: day(2026, 2, 28))))
        #expect(!NativeMonthStep.isWholeMonth(try FinancialDateRange(start: day(2026, 2, 1), end: day(2026, 2, 27))))
        #expect(!NativeMonthStep.isWholeMonth(try FinancialDateRange(start: day(2026, 1, 1), end: day(2026, 2, 28))))
    }
}
