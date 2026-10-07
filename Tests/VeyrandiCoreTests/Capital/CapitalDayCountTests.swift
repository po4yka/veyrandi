import Testing
import VeyrandiCore

struct CapitalDayCountTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let convention: DepositDayCount
        let start: [Int]
        let end: [Int]
        let numerator: String
        let denominator: String
        var testDescription: String { "\(convention) \(start) to \(end)" }
    }

    /// Expected values are worked by hand from the day-count rules, not from the implementation.
    static let cases: [Case] = [
        Case(convention: .actual365, start: [2024, 1, 1], end: [2025, 1, 1], numerator: "366", denominator: "365"),
        Case(convention: .actual360, start: [2026, 1, 1], end: [2026, 4, 1], numerator: "90", denominator: "360"),
        Case(convention: .actual365, start: [2024, 2, 28], end: [2024, 3, 1], numerator: "2", denominator: "365"),
        Case(convention: .actual365, start: [2025, 2, 28], end: [2025, 3, 1], numerator: "1", denominator: "365"),
        Case(convention: .thirtyU360, start: [2026, 1, 31], end: [2026, 3, 31], numerator: "60", denominator: "360"),
        Case(convention: .thirtyU360, start: [2025, 2, 28], end: [2025, 3, 31], numerator: "30", denominator: "360"),
        Case(convention: .thirtyU360, start: [2025, 2, 28], end: [2026, 2, 28], numerator: "360", denominator: "360"),
        Case(
            convention: .thirty360ISDA, start: [2026, 1, 30], end: [2026, 3, 31], numerator: "60", denominator: "360"),
        Case(
            convention: .thirty360ISDA, start: [2026, 1, 31], end: [2026, 3, 31], numerator: "60", denominator: "360"),
        Case(
            convention: .thirty360ISDA, start: [2026, 1, 15], end: [2026, 3, 31], numerator: "76", denominator: "360"),
        Case(convention: .thirtyE360, start: [2026, 1, 31], end: [2026, 3, 31], numerator: "60", denominator: "360"),
    ]

    @Test(arguments: cases)
    func yearFractionMatchesTheHandWorkedValue(_ example: Case) throws {
        let start = try FinancialDate(year: example.start[0], month: example.start[1], day: example.start[2])
        let end = try FinancialDate(year: example.end[0], month: example.end[1], day: example.end[2])
        let expected = try ExactRational(
            numerator: ExactDecimal(example.numerator), denominator: ExactDecimal(example.denominator))
        let actual = try CapitalDayCount.yearFraction(from: start, to: end, convention: example.convention)
        #expect(actual == expected)
    }

    @Test func endBeforeStartIsRejected() throws {
        let start = try FinancialDate(year: 2026, month: 3, day: 1)
        let end = try FinancialDate(year: 2026, month: 2, day: 1)
        #expect(throws: DomainValidationError.outOfRange("accrual dates")) {
            try CapitalDayCount.yearFraction(from: start, to: end, convention: .actual365)
        }
    }
}
