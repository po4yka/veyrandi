import Testing
import VeyrandiCore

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

    @Test("Zero added on either side keeps the other fraction")
    func zeroSum() throws {
        let third = try ExactRational(numerator: .one, denominator: ExactDecimal("-3"))
        for sum in [try third.adding(.zero), try ExactRational.zero.adding(third)] {
            #expect(sum == third)
            #expect(sum.canonicalNumerator == "-1")
            #expect(sum.canonicalDenominator == "3")
        }
        #expect(try ExactRational.zero.adding(.zero) == .zero)
    }

    @Test("Equivalent finite operands reduce to one canonical fraction")
    func canonicalFraction() throws {
        let value = try ExactRational(numerator: ExactDecimal("2"), denominator: ExactDecimal("6"))
        let same = try ExactRational(numerator: .one, denominator: ExactDecimal("3"))
        #expect(value.canonicalNumerator == "1")
        #expect(value.canonicalDenominator == "3")
        #expect(value == same)
    }

    /// Reference fraction on `Int` with an independent Euclid reduction.
    private struct Fraction: Equatable {
        let numerator: Int
        let denominator: Int

        init(_ numerator: Int, _ denominator: Int) {
            var divisor = abs(numerator), other = abs(denominator)
            while other != 0 { (divisor, other) = (other, divisor % other) }
            let common = max(divisor, 1)
            let sign = denominator < 0 ? -1 : 1
            self.numerator = sign * numerator / common
            self.denominator = sign * denominator / common
        }

        func adding(_ rhs: Self) -> Self {
            Self(numerator * rhs.denominator + rhs.numerator * denominator, denominator * rhs.denominator)
        }

        func multiplied(by rhs: Self) -> Self { Self(numerator * rhs.numerator, denominator * rhs.denominator) }

        func divided(by rhs: Self) -> Self { Self(numerator * rhs.denominator, denominator * rhs.numerator) }
    }

    private func rational(_ value: Fraction) throws -> ExactRational {
        try ExactRational(
            numerator: ExactDecimal(String(value.numerator)), denominator: ExactDecimal(String(value.denominator)))
    }

    @Test("Seeded operation chains stay reduced with a positive denominator and hash by value")
    func canonicalReduction() throws {
        var generator = SplitMix64(seed: 0x5EED_0F34)
        for _ in 0..<500 {
            var expected = Fraction(
                Int.random(in: -999...999, using: &generator), Int.random(in: 1...999, using: &generator))
            var actual = try rational(expected)
            #expect(actual.canonicalNumerator == String(expected.numerator))
            #expect(actual.canonicalDenominator == String(expected.denominator))
            for _ in 0..<3 {
                let operand = Fraction(
                    Int.random(in: 1...999, using: &generator) * (Bool.random(using: &generator) ? 1 : -1),
                    Int.random(in: 1...999, using: &generator))
                let other = try rational(operand)
                switch Int.random(in: 0..<3, using: &generator) {
                case 0:
                    expected = expected.adding(operand)
                    actual = try actual.adding(other)
                case 1:
                    expected = expected.multiplied(by: operand)
                    actual = try actual.multiplied(by: other)
                default:
                    expected = expected.divided(by: operand)
                    actual = try actual.divided(by: other)
                }
                #expect(actual.canonicalNumerator == String(expected.numerator))
                #expect(actual.canonicalDenominator == String(expected.denominator))
                let rebuilt = try rational(expected)
                #expect(actual == rebuilt)
                #expect(actual.hashValue == rebuilt.hashValue)
                if abs(expected.numerator) > 1_000_000 || expected.denominator > 1_000_000 { break }
            }
        }
    }

    @Test(
        "Multi-limb operands reduce to the lowest terms with a positive denominator",
        arguments: [
            (
                "2436536037139274848426648041855199640", "222441237013097772832573818088631034",
                "6686817703467044660", "610466653875831171"
            ),
            (
                "-113687759736024268028651871389377035", "1269387586267799319268864282729712065",
                "-651718759535842119", "7276805392361912821"
            ),
            (
                "1811872463255073714315998746977138042", "35411247507059077834734272391005658",
                "6502400916308486309", "127082966879392341"
            ),
            (
                "-9303900201875727353807425934276206162", "6585461233840222488256295344200448346",
                "-9763244160839084437", "6910592820499118921"
            ),
        ])
    func multiLimbReduction(top: String, bottom: String, lowTop: String, lowBottom: String) throws {
        let value = try ExactRational(numerator: ExactDecimal(top), denominator: ExactDecimal(bottom))
        #expect(value.canonicalNumerator == lowTop)
        #expect(value.canonicalDenominator == lowBottom)
        #expect(try value.negated().canonicalDenominator == lowBottom)
    }
}
