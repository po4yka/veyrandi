import CostOfLifeCore
import Testing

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
}
