import Testing

@testable import VeyrandiCore

@Suite("Big-integer division")
struct UnsignedMagnitudeTests {
    private let base: UInt32 = 1_000_000_000

    private func magnitude(_ digits: String) -> UnsignedMagnitude {
        UnsignedMagnitude(finiteDecimalDigits: digits)
    }

    /// Checks `q * b + r == a` and `r < b`, which determine the quotient and remainder uniquely.
    private func expectDivisionIdentity(_ dividend: UnsignedMagnitude, _ divisor: UnsignedMagnitude) throws {
        let result = try dividend.quotientAndRemainder(dividingBy: divisor)
        #expect(result.remainder < divisor)
        #expect(try result.quotient.multiplied(by: divisor).adding(result.remainder) == dividend)
    }

    private func randomMagnitude(limbs count: Int, using generator: inout SplitMix64) throws -> UnsignedMagnitude {
        let special: [UInt32] = [0, 1, base - 1, base / 2, base / 2 - 1]
        var values = (0..<count).map { _ in
            Bool.random(using: &generator)
                ? special[Int.random(in: 0..<special.count, using: &generator)]
                : UInt32.random(in: 0..<base, using: &generator)
        }
        if values.last == 0 { values[values.count - 1] = 1 }
        return try UnsignedMagnitude(checked: values)
    }

    @Test(
        "Limb-boundary vectors divide exactly",
        arguments: [
            ("1000000000000000000", "1000000000", "1000000000", "0"),
            ("999999999999999999", "1000000000", "999999999", "999999999"),
            ("999999999999999999", "999999999", "1000000001", "0"),
            ("1000000000000000000", "999999999", "1000000001", "1"),
            ("999999999", "1000000000", "0", "999999999"),
            ("1000000000", "1000000001", "0", "1000000000"),
            ("1000000000000000000000000000", "999999999999999999", "1000000000", "1000000000"),
            // Vectors found with Python integers where the quotient estimate is one too large (add-back step).
            ("658995368000000000499999999", "1000000000000000001", "658995367", "999999999841004632"),
            (
                "999999999499999999500000001500000000499999999", "999999999000000001999999999",
                "1000000000499999997", "999999998500000006999999996"
            ),
        ])
    func boundaryVectors(dividend: String, divisor: String, quotient: String, remainder: String) throws {
        let result = try magnitude(dividend).quotientAndRemainder(dividingBy: magnitude(divisor))
        #expect(result.quotient.decimalString == quotient)
        #expect(result.remainder.decimalString == remainder)
    }

    @Test("Seeded operands from 1 to 2,000 digits satisfy the division identity")
    func seededIdentity() throws {
        var generator = SplitMix64(seed: 0xD1B_728)
        for _ in 0..<400 {
            let dividendLimbs = Int.random(in: 1...223, using: &generator)
            let divisorLimbs = Int.random(in: 1...dividendLimbs, using: &generator)
            try expectDivisionIdentity(
                randomMagnitude(limbs: dividendLimbs, using: &generator),
                randomMagnitude(limbs: divisorLimbs, using: &generator))
        }
    }

    @Test("Division works at the 4,096-digit boundary without a checked intermediate")
    func boundaryDivision() throws {
        let dividend = magnitude("1" + String(repeating: "0", count: 4094) + "7")
        try expectDivisionIdentity(dividend, magnitude("1" + String(repeating: "0", count: 4093) + "3"))
        try expectDivisionIdentity(dividend, magnitude("9" + String(repeating: "9", count: 4090)))
        try expectDivisionIdentity(dividend, dividend)
        #expect(throws: DomainValidationError.invalidValue("division by zero")) {
            try dividend.quotientAndRemainder(dividingBy: .zero)
        }
    }

    // Fibonacci numbers are built by addition only, so they are independent of the division code.
    private func fibonacci(_ index: Int) throws -> UnsignedMagnitude {
        var previous = UnsignedMagnitude.zero
        var current = UnsignedMagnitude.one
        for _ in 0..<index { (previous, current) = (current, try previous.adding(current)) }
        return previous
    }

    @Test(
        "The greatest common divisor of Fibonacci numbers is the Fibonacci number at the index gcd",
        .timeLimit(.minutes(1)))
    func fibonacciGreatestCommonDivisor() throws {
        let sixThousand = try fibonacci(6000)
        let ninethousand = try fibonacci(9000)
        #expect(sixThousand.decimalString.count > 1_200)
        #expect(
            try UnsignedMagnitude.greatestCommonDivisor(ninethousand, sixThousand) == fibonacci(3000))
        #expect(try UnsignedMagnitude.greatestCommonDivisor(fibonacci(9000), fibonacci(8999)) == .one)
    }

    @Test("Digit counting follows the decimal length at limb boundaries")
    func digitCountAtLimbBoundaries() throws {
        for digits in [1, 9, 10, 18, 19, 4096] {
            let value = try UnsignedMagnitude(checked: magnitude("1" + String(repeating: "0", count: digits - 1)).limbs)
            #expect(value.decimalString.count == digits)
            #expect(throws: DomainValidationError.outOfRange("rational representation")) {
                try UnsignedMagnitude(checked: magnitude(String(repeating: "9", count: 4097)).limbs)
            }
        }
        #expect(throws: DomainValidationError.outOfRange("rational representation")) {
            try magnitude("1" + String(repeating: "0", count: 4095)).multiplied(by: magnitude("10"))
        }
        #expect(
            try magnitude("1" + String(repeating: "0", count: 2047)).multiplied(
                by: magnitude("1" + String(repeating: "0", count: 2047))
            ).decimalString.count == 4095)
    }

    @Test(
        "Scaling by a power of ten appends zero digits and keeps the digit limit",
        arguments: [0, 1, 8, 9, 10, 17, 18, 19, 27, 127])
    func powerOfTenScaling(exponent: Int) throws {
        for digits in ["1", "7", "999999999", "1000000000", "123456789012345678901"] {
            let result = try magnitude(digits).scaledByPowerOfTen(exponent)
            #expect(result.decimalString == digits + String(repeating: "0", count: exponent))
        }
        #expect(try UnsignedMagnitude.zero.scaledByPowerOfTen(exponent) == .zero)
        #expect(try magnitude("1").scaledByPowerOfTen(4095).decimalDigitCount == 4096)
        #expect(throws: DomainValidationError.outOfRange("rational representation")) {
            try magnitude("10").scaledByPowerOfTen(4095)
        }
        #expect(throws: DomainValidationError.outOfRange("rational representation")) {
            try magnitude("1").scaledByPowerOfTen(4097)
        }
    }

    @Test(
        "A limb at or above the base is rejected", arguments: [[1_000_000_000], [5, 1_000_000_000], [UInt32.max, 1]])
    func limbRange(limbs: [UInt32]) {
        #expect(throws: DomainValidationError.invalidValue("magnitude limb")) {
            try UnsignedMagnitude(checked: limbs)
        }
    }

    @Test("The largest valid limb is accepted")
    func largestLimb() throws {
        #expect(try UnsignedMagnitude(checked: [999_999_999, 999_999_999]).decimalString == "999999999999999999")
    }
}
