import Testing
import VeyrandiApplication
import VeyrandiCore

struct LedgerValueAvailabilityTests {
    @Test func validDatesAndRangesAreBuilt() throws {
        let start = try #require(FinancialDate.ifValid(year: 2026, month: 2, day: 28))
        #expect(start == (try FinancialDate(year: 2026, month: 2, day: 28)))
        let end = try #require(start.addingDaysIfInRange(3))
        #expect(end == (try FinancialDate(year: 2026, month: 3, day: 3)))
        let range = try #require(FinancialDateRange.ifValid(start: start, end: end))
        #expect(range.start == start)
        #expect(range.end == end)
    }

    @Test func invalidDatesAndRangesAreNil() throws {
        #expect(FinancialDate.ifValid(year: 2026, month: 2, day: 30) == nil)
        #expect(FinancialDate.ifValid(year: 10_000, month: 1, day: 1) == nil)
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(last.addingDaysIfInRange(1) == nil)
        let early = try FinancialDate(year: 2026, month: 1, day: 1)
        #expect(FinancialDateRange.ifValid(start: last, end: early) == nil)
    }
}
