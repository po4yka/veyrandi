import CostOfLifeCore
import Testing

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
}
