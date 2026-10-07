import Testing
import VeyrandiCore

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
    @Test("Subtraction and multiplication fail instead of rounding past 38 digits")
    func subtractionAndMultiplicationLoss() throws {
        let huge = try ExactDecimal("1000000000000000000000000000000000000000")
        let tiny = try ExactDecimal("0.001")
        #expect(throws: DomainValidationError.precisionLoss) { try huge.adding(tiny) }
        #expect(throws: DomainValidationError.precisionLoss) { try huge.subtracting(tiny) }
        let left = try ExactDecimal("12345678901234567890123")
        let right = try ExactDecimal("1234567890123456789")
        #expect(throws: DomainValidationError.precisionLoss) { try left.multiplied(by: right) }
        // Worked example: 99999999999999999999 * 999999999999999999 = 10^38 - 10^20 - 10^18 + 1 (38 digits).
        let product = try ExactDecimal("99999999999999999999").multiplied(by: ExactDecimal("999999999999999999"))
        #expect(product.canonicalString == "99999999999999999899000000000000000001")
        #expect(try ExactDecimal("0.5").multiplied(by: ExactDecimal("0.5")) == ExactDecimal("0.25"))
        #expect(try ExactDecimal("-3").negated() == ExactDecimal("3"))
        #expect(try ExactDecimal.zero.negated() == .zero)
    }
    @Test("Multiplication cannot wrap the decimal exponent")
    func exponentRange() throws {
        let tiny65 = try ExactDecimal("0." + String(repeating: "0", count: 64) + "1")
        let tiny100 = try ExactDecimal("0." + String(repeating: "0", count: 99) + "1")
        #expect(throws: DomainValidationError.outOfRange("decimal")) { try tiny65.multiplied(by: tiny65) }
        #expect(throws: DomainValidationError.outOfRange("decimal")) { try tiny100.multiplied(by: tiny100) }
        let big65 = try ExactDecimal("1" + String(repeating: "0", count: 65))
        #expect(try tiny65.multiplied(by: big65) == .one)
    }
    @Test("Division by zero is named")
    func divisionByZero() throws {
        #expect(throws: DomainValidationError.invalidValue("division by zero")) {
            try ExactDecimal.one.divided(by: .zero)
        }
    }
}
