import Testing
import VeyrandiCore

@Suite("Rational resource boundaries")
struct RationalResourceTests {
    @Test("The checked representation accepts its boundary and rejects growth without mutation")
    func checkedBoundary() throws {
        var huge = try ExactRational(ExactDecimal("1" + String(repeating: "0", count: 127)))
        for _ in 0..<5 { huge = try huge.multiplied(by: huge) }
        let boundary = try huge.multiplied(by: ExactRational(ExactDecimal("1" + String(repeating: "0", count: 31))))
        #expect(boundary.canonicalNumerator.count == 4096)
        #expect(throws: DomainValidationError.outOfRange("rational representation")) {
            try boundary.multiplied(by: ExactRational(ExactDecimal("10")))
        }
        #expect(boundary.canonicalNumerator == "1" + String(repeating: "0", count: 4095))
        #expect(boundary.canonicalDenominator == "1")
    }

    @Test("Comparison does not need oversized cross products")
    func comparisonWithoutGrowth() throws {
        var huge = try ExactRational(ExactDecimal("1" + String(repeating: "0", count: 127)))
        for _ in 0..<5 { huge = try huge.multiplied(by: huge) }
        let first = try huge.adding(.one).divided(by: huge)
        let next = try huge.adding(ExactRational(ExactDecimal("2"))).divided(by: huge.adding(.one))
        #expect(try first.compared(to: next) == .orderedDescending)
        #expect(try first.negated().compared(to: next.negated()) == .orderedAscending)
        #expect(try first.compared(to: first) == .orderedSame)
    }

    @Test("Cross cancellation prevents oversized products that reduce to one or zero")
    func cancellationBeforeGrowth() throws {
        var huge = try ExactRational(ExactDecimal("1" + String(repeating: "0", count: 127)))
        for _ in 0..<5 { huge = try huge.multiplied(by: huge) }
        let fraction = try huge.adding(.one).divided(by: huge)
        let inverse = try ExactRational.one.divided(by: fraction)
        #expect(try fraction.multiplied(by: inverse) == .one)
        #expect(try fraction.subtracting(fraction) == .zero)
    }

    /// A random 38-digit positive integer.
    private static func factor(_ generator: inout SplitMix64) throws -> ExactRational {
        var digits = String(Int.random(in: 1...9, using: &generator))
        for _ in 1..<38 { digits += String(Int.random(in: 0...9, using: &generator)) }
        return try ExactRational(ExactDecimal(digits))
    }

    /// A product of `count` random 38-digit integers, about `38 * count` digits.
    private static func product(_ count: Int, _ generator: inout SplitMix64) throws -> ExactRational {
        var result = ExactRational.one
        for _ in 0..<count { result = try result.multiplied(by: factor(&generator)) }
        return result
    }

    /// A positive fraction whose numerator and denominator each have about `38 * count` digits.
    private static func fraction(_ count: Int, _ generator: inout SplitMix64) throws -> ExactRational {
        try product(count, &generator).divided(by: product(count, &generator))
    }

    @Test(
        "Large random fractions keep exact identities",
        .timeLimit(.minutes(1)),
        arguments: [(UInt64(1), 7), (UInt64(2), 13), (UInt64(3), 26)])
    func fractionIdentities(seed: UInt64, factorCount: Int) throws {
        // Each operand has two parts of 38 * factorCount digits: about 530, 990 and 1,980 digits in total.
        var generator = SplitMix64(seed: seed)
        let x = try Self.fraction(factorCount, &generator)
        let y = try Self.fraction(factorCount, &generator)
        #expect(x.canonicalNumerator.count + x.canonicalDenominator.count >= 60 * factorCount)  // reduction removes only small common factors
        #expect(try x.adding(y).subtracting(y) == x)
        #expect(try x.multiplied(by: y).divided(by: y) == x)
        #expect(try x.subtracting(y).adding(y) == x)
        let sum = try x.adding(y)
        #expect(try sum.compared(to: x) == .orderedDescending)
        #expect(try x.compared(to: sum) == .orderedAscending)
        let forward = try x.compared(to: y)
        let backward = try y.compared(to: x)
        #expect(forward != .orderedSame)
        #expect(forward == (backward == .orderedAscending ? .orderedDescending : .orderedAscending))
        #expect(try x.compared(to: x.adding(.zero)) == .orderedSame)
    }

    @Test(
        "Large integers keep exact identities near 2,000 digits",
        .timeLimit(.minutes(1)))
    func integerIdentities() throws {
        var generator = SplitMix64(seed: 4)
        let x = try Self.product(52, &generator)
        let y = try Self.product(52, &generator)
        #expect(x.canonicalNumerator.count >= 37 * 52)  // a product of n 38-digit integers has at least 37n + 1 digits
        #expect(try x.multiplied(by: y).divided(by: y) == x)
        #expect(try x.adding(y).subtracting(y) == x)
    }

    @Test(
        "Quantization brackets the exact value at every large size",
        .timeLimit(.minutes(1)),
        arguments: [(UInt64(5), 7), (UInt64(6), 26)])
    func quantizationBracket(seed: UInt64, factorCount: Int) throws {
        var generator = SplitMix64(seed: seed)
        let x = try Self.fraction(factorCount, &generator)
        let unit = try ExactRational(
            numerator: .one, denominator: ExactDecimal("1" + String(repeating: "0", count: 20)))
        let down = try x.quantized(using: DecimalQuantization(scale: 20, rounding: .towardZero))
        let up = try x.quantized(using: DecimalQuantization(scale: 20, rounding: .awayFromZero))
        let nearest = try x.quantized(using: DecimalQuantization(scale: 20))
        let lower = ExactRational(down.value)
        // lower <= x < lower + 10^-20 for a positive x, and the upper bound is one unit above the lower one.
        #expect(try x.compared(to: lower) != .orderedAscending)
        #expect(try x.compared(to: lower.adding(unit)) == .orderedAscending)
        #expect(try ExactRational(up.value) == lower.adding(unit))
        #expect(down.wasRounded && up.wasRounded && nearest.wasRounded)
        #expect(nearest.value == down.value || nearest.value == up.value)
        // The negated value rounds to the negated bounds.
        let mirrored = try x.negated().quantized(using: DecimalQuantization(scale: 20, rounding: .towardZero))
        #expect(try mirrored.value == down.value.negated())
    }
}
