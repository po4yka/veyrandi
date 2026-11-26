import Testing
import VeyrandiCore

struct ExactDecimalTests {
    @Test func exactAdditionPreservesAllPlacesAtTheFastArithmeticBoundary() throws {
        let large = try ExactDecimal("999999999999999999.999999999999999999")
        let small = try ExactDecimal("0.000000000000000001")
        #expect(try large.adding(small).canonicalString == "1000000000000000000")
        #expect(try large.adding(large).canonicalString == "1999999999999999999.999999999999999998")
        #expect(try large.adding(large.negated()).isZero)
        #expect(
            try large.adding(ExactDecimal("0.0000000000000000001")).canonicalString
                == "999999999999999999.9999999999999999991")
    }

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
    @Test("Hash separates 38-digit values and agrees with equality")
    func hashStrength() throws {
        let left = try ExactDecimal("99999999999999999999999999999999999998")
        let right = try ExactDecimal("99999999999999999999999999999999999999")
        #expect(left != right)
        #expect(left.hashValue != right.hashValue)
        let padded = try ExactDecimal("1.50")
        let plain = try ExactDecimal("1.5")
        #expect(padded == plain)
        #expect(padded.hashValue == plain.hashValue)
        let rounded = try ExactDecimal("1.005").rounded(scale: 2)
        #expect(rounded == ExactDecimal.one)
        #expect(rounded.hashValue == ExactDecimal.one.hashValue)
        let base = "1" + String(repeating: "0", count: 33)
        var members = Set<ExactDecimal>()
        for index in 0..<5_000 {
            let suffix = String(index)
            members.insert(try ExactDecimal(base + String(repeating: "0", count: 4 - suffix.count) + suffix))
        }
        #expect(members.count == 5_000)
    }
    @Test("Values with more than 38 significant digits fail, including 2^127 and 2^128 - 1")
    func digitLimit() throws {
        #expect(throws: DomainValidationError.precisionLoss) {
            try ExactDecimal("340282366920938463463374607431768211455")
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try ExactDecimal("170141183460469231731687303715884105728")
        }
        let largest = try ExactDecimal("99999999999999999999999999999999999999")
        let sum = try largest.adding(.one)
        #expect(sum.canonicalString == "1" + String(repeating: "0", count: 38))
        #expect(try sum.subtracting(.one) == largest)
    }
    @Test("Subtraction and multiplication accept 38 digits and reject 39")
    func digitBoundary() throws {
        let largest = try ExactDecimal("99999999999999999999999999999999999999")
        #expect(try largest.subtracting(.one).canonicalString == "99999999999999999999999999999999999998")
        #expect(try largest.negated().subtracting(.one).canonicalString == "-100000000000000000000000000000000000000")
        #expect(throws: DomainValidationError.precisionLoss) { try largest.subtracting(ExactDecimal("0.1")) }
        #expect(throws: DomainValidationError.precisionLoss) { try largest.negated().subtracting(ExactDecimal("0.1")) }
        let ten19 = try ExactDecimal("10000000000000000000")
        let below = try ten19.subtracting(.one)
        #expect(try ten19.multiplied(by: below).canonicalString == "99999999999999999990000000000000000000")
        #expect(try below.multiplied(by: below).canonicalString == "99999999999999999980000000000000000001")
        #expect(throws: DomainValidationError.precisionLoss) { try largest.multiplied(by: ExactDecimal("3")) }
        #expect(throws: DomainValidationError.precisionLoss) { try largest.negated().multiplied(by: ExactDecimal("3")) }
    }
}
