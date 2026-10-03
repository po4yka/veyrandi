import CostOfLifeCore
import Testing

struct ExactDecimalTests {
    @Test("Exact input rejects a trailing nonnumeric suffix")
    func rejectsPartialParse() throws {
        #expect(throws: DomainValidationError.self) { try ExactDecimal("12garbage") }
    }
    @Test(
        "Fiat rounding uses half-even, including negative ties",
        arguments: [
            ("1.005", "1.00"), ("1.015", "1.02"), ("-1.005", "-1.00"),
        ])
    func roundsHalfEven(input: String, expected: String) throws {
        let result = try ExactDecimal(input).rounded(scale: 2)
        #expect(result == (try ExactDecimal(expected)))
    }
    @Test(
        "Exact division cannot silently accept a repeating approximation",
        arguments: [
            ("10", "3"), ("1", "3"), ("2", "3"), ("1", "7"), ("1", "6"), ("100", "9"),
        ])
    func rejectsRepeatingDivision(numerator: String, denominator: String) throws {
        let value = try ExactDecimal(numerator)
        let divisor = try ExactDecimal(denominator)
        #expect(throws: DomainValidationError.precisionLoss) { try value.divided(by: divisor) }
    }
    @Test("Exact arithmetic preserves terminating division and rejects loss or overflow")
    func checkedArithmetic() throws {
        #expect(try ExactDecimal("1").divided(by: ExactDecimal("8")) == ExactDecimal("0.125"))
        #expect(throws: DomainValidationError.self) { try ExactDecimal.one.divided(by: .zero) }
        let huge = try ExactDecimal("1000000000000000000000000000000000000000")
        #expect(throws: DomainValidationError.self) { try huge.adding(ExactDecimal("0.001")) }
        #expect(throws: DomainValidationError.self) {
            try ExactDecimal("99999999999999999999999999999999999999999999999")
        }
        #expect(throws: DomainValidationError.self) { try ExactDecimal(" 1") }
        #expect(throws: DomainValidationError.self) { try ExactDecimal("1e2") }
        #expect(try ExactDecimal("-000.000") == .zero)
    }
}
