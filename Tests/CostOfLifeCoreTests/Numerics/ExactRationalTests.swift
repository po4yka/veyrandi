import CostOfLifeCore
import Testing

@Suite("Exact rational arithmetic")
struct ExactRationalTests {
    @Test(
        "Signed finite operands retain canonical arithmetic identities",
        arguments: [
            ("2.5", "-0.75", "1.75", "3.25", "-1.875"),
            ("-2.5", "0.75", "-1.75", "-3.25", "-1.875"),
            ("0", "-0.75", "-0.75", "0.75", "0"),
        ])
    func signedArithmetic(left: String, right: String, sum: String, difference: String, product: String) throws {
        let lhs = try ExactRational(ExactDecimal(left))
        let rhs = try ExactRational(ExactDecimal(right))
        #expect(try lhs.adding(rhs) == ExactRational(ExactDecimal(sum)))
        #expect(try lhs.subtracting(rhs) == ExactRational(ExactDecimal(difference)))
        #expect(try lhs.multiplied(by: rhs) == ExactRational(ExactDecimal(product)))
        #expect(try lhs.adding(rhs) == rhs.adding(lhs))
        #expect(try lhs.adding(rhs).subtracting(rhs) == lhs)
        #expect(try lhs.multiplied(by: rhs).divided(by: rhs) == lhs)
        #expect(try lhs.negated().negated() == lhs)
        #expect(try ExactRational(numerator: ExactDecimal(left), denominator: ExactDecimal("-1")) == lhs.negated())
    }

    @Test("Zero denominator and zero divisor cannot create exact values")
    func zeroDivision() throws {
        #expect(throws: DomainValidationError.invalidValue("zero rational denominator")) {
            try ExactRational(numerator: .one, denominator: .zero)
        }
        #expect(throws: DomainValidationError.invalidValue("division by zero")) {
            try ExactRational.one.divided(by: .zero)
        }
    }

    @Test("One third plus one sixth remains the exact reduced one half")
    func recurringFractionSum() throws {
        let third = try ExactRational(numerator: .one, denominator: ExactDecimal("3"))
        let sixth = try ExactRational(numerator: .one, denominator: ExactDecimal("6"))
        let result = try third.adding(sixth)
        #expect(result == (try ExactRational(ExactDecimal("0.5"))))
        #expect(result.canonicalNumerator == "1")
        #expect(result.canonicalDenominator == "2")
    }

    @Test("Equivalent finite operands reduce to one canonical fraction")
    func canonicalFraction() throws {
        let value = try ExactRational(numerator: ExactDecimal("2"), denominator: ExactDecimal("6"))
        let same = try ExactRational(numerator: .one, denominator: ExactDecimal("3"))
        #expect(value.canonicalNumerator == "1")
        #expect(value.canonicalDenominator == "3")
        #expect(value == same)
    }
}
