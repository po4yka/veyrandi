import Testing
import VeyrandiCore

struct InvestmentRationalRepresentationTests {
    @Test func largeDerivedExactRationalRoundTripsWithoutDecimalConversion() throws {
        let operand = try ExactDecimal("99999999999999999999999999999999999999")
        let large = try ExactRational(operand).multiplied(by: ExactRational(operand)).divided(
            by: ExactRational(try ExactDecimal("7")))
        #expect(large.canonicalNumerator.count > 38)
        #expect(large.canonicalDenominator == "7")
        let restored = try ExactRational(
            canonicalNumerator: large.canonicalNumerator, canonicalDenominator: large.canonicalDenominator)
        #expect(restored == large)
        for (numerator, denominator) in [
            ("+1", "3"), ("01", "3"), ("-0", "1"), ("2", "4"), ("1", "0"), ("1", "-1"), ("1e2", "3"),
        ] {
            #expect(throws: DomainValidationError.self) {
                try ExactRational(canonicalNumerator: numerator, canonicalDenominator: denominator)
            }
        }
        let maximum = try ExactRational(
            canonicalNumerator: "1" + String(repeating: "0", count: 4095), canonicalDenominator: "1")
        #expect(maximum.canonicalNumerator.count == 4096)
        #expect(throws: DomainValidationError.self) {
            try ExactRational(canonicalNumerator: String(repeating: "9", count: 4097), canonicalDenominator: "1")
        }
    }
}
