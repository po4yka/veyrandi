import Testing
import VeyrandiCore

struct ExactDecimalScalingTests {
    @Test(arguments: [
        ("0.0001", 2, "0.01"), ("1", -2, "0.01"), ("-12.5", 2, "-1250"), ("0", 255, "0"),
        ("0." + String(repeating: "0", count: 127) + "1", 2, "0." + String(repeating: "0", count: 125) + "1"),
        ("1", 127, "1" + String(repeating: "0", count: 127)),
        ("12345678901234567890123456789012345678", 2, "1234567890123456789012345678901234567800"),
    ])
    func scalingPreservesEveryAcceptedDigit(input: String, shift: Int, expected: String) throws {
        #expect(try ExactDecimal(input).scaledByPowerOfTen(shift) == ExactDecimal(expected))
        #expect(try ExactDecimal(expected).scaledByPowerOfTen(-shift) == ExactDecimal(input))
    }
    @Test func scalingRejectsAnUnsupportedShiftOrResult() throws {
        #expect(throws: DomainValidationError.outOfRange("decimal exponent shift")) {
            try ExactDecimal.one.scaledByPowerOfTen(Int.max)
        }
        #expect(throws: DomainValidationError.outOfRange("decimal exponent shift")) {
            try ExactDecimal.one.scaledByPowerOfTen(Int.min)
        }
        #expect(throws: DomainValidationError.outOfRange("decimal")) {
            try ExactDecimal.one.scaledByPowerOfTen(128)
        }
        let smallest = try ExactDecimal("0." + String(repeating: "0", count: 127) + "1")
        #expect(throws: DomainValidationError.outOfRange("decimal")) { try smallest.scaledByPowerOfTen(-1) }
    }
}
