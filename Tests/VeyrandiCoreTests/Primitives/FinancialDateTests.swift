import Testing
import VeyrandiCore

struct FinancialDateTests {
    @Test("Gregorian financial days reject impossible month days")
    func rejectsImpossibleDay() throws {
        #expect(throws: DomainValidationError.self) { try FinancialDate(year: 2026, month: 2, day: 30) }
    }
    @Test("Day arithmetic uses Gregorian leap rules without a local time zone")
    func calendarBoundaries() throws {
        let leap = try FinancialDate(year: 2000, month: 2, day: 28)
        #expect(try leap.adding(days: 2) == FinancialDate(year: 2000, month: 3, day: 1))
        #expect(throws: DomainValidationError.self) { try FinancialDate(year: 1900, month: 2, day: 29) }
        let historical = try FinancialDate(year: 1582, month: 10, day: 4)
        #expect(try historical.adding(days: 1) == FinancialDate(year: 1582, month: 10, day: 5))
        #expect(throws: DomainValidationError.self) { try leap.adding(days: Int.max) }
        #expect(throws: DomainValidationError.self) { try FinancialDate(year: 1, month: 1, day: 1).adding(days: -1) }
        let maximum = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(try maximum.adding(days: 0) == maximum)
        #expect(throws: DomainValidationError.self) { try maximum.adding(days: 1) }
        #expect(leap.days(to: try leap.adding(days: 366)) == 366)
    }
    @Test("A date range rejects a reversed pair and includes both boundaries")
    func dateRange() throws {
        let start = try FinancialDate(year: 2026, month: 2, day: 28)
        let end = try FinancialDate(year: 2026, month: 3, day: 1)
        #expect(throws: DomainValidationError.invalidValue("financial date range")) {
            try FinancialDateRange(start: end, end: start)
        }
        let range = try FinancialDateRange(start: start, end: end)
        #expect(range.contains(start) && range.contains(end))
        let before = try start.adding(days: -1)
        let after = try end.adding(days: 1)
        #expect(!range.contains(before) && !range.contains(after))
        let single = try FinancialDateRange(start: start, end: start)
        #expect(single.contains(start) && !single.contains(end))
    }
    @Test(
        "Day arithmetic round-trips at calendar edges",
        arguments: [(1, 1, 1), (1582, 10, 4), (1900, 2, 28), (2000, 2, 29), (2026, 12, 31), (9999, 12, 31)])
    func dayIndexRoundTrip(year: Int, month: Int, day: Int) throws {
        let date = try FinancialDate(year: year, month: month, day: day)
        for offset in [0, 1, 59, 365, 366, 146_097] {
            if let later = try? date.adding(days: offset) {
                #expect(date.days(to: later) == offset)
                #expect(try later.adding(days: -offset) == date)
            } else {
                #expect(year == 9999)
            }
        }
        // 1-1-1 is day zero and 400 Gregorian years are 146,097 days.
        #expect(
            try FinancialDate(year: 1, month: 1, day: 1).adding(days: 146_097)
                == FinancialDate(year: 401, month: 1, day: 1))
        #expect(
            try FinancialDate(year: 1, month: 1, day: 1).days(to: FinancialDate(year: 9999, month: 12, day: 31))
                == 3_652_058)
    }
}
