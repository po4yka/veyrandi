import Testing
import VeyrandiCore

@Suite("Ordered exact intervals")
struct NumericIntervalTests {
    @Test("Thirds and negative ranges round outward with retained quantity units")
    func thirdsAndTypedBounds() throws {
        let third = try ExactRational(numerator: .one, denominator: ExactDecimal("3"))
        let twoThirds = try third.multiplied(by: ExactRational(ExactDecimal("2")))
        let typed = try QuantityInterval(
            lower: ExactQuantity(value: third, unit: .money(.eur)),
            upper: ExactQuantity(value: twoThirds, unit: .money(.eur))
        )
        let result = try typed.quantizedOutward(scale: 2)
        #expect(result.lower.value == (try ExactDecimal("0.33")))
        #expect(result.upper.value == (try ExactDecimal("0.67")))
        #expect(result.unit == .money(.eur))
        #expect(result.basis == typed)
        let negative = try RationalInterval(lower: twoThirds.negated(), upper: third.negated())
        let rounded = try negative.quantizedOutward(scale: 2)
        #expect(rounded.lower.value == (try ExactDecimal("-0.67")))
        #expect(rounded.upper.value == (try ExactDecimal("-0.33")))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try QuantityInterval(lower: typed.lower, upper: ExactQuantity(value: twoThirds, unit: .money(.usd)))
        }
        let point = try RationalInterval(lower: .one, upper: .one).quantizedOutward(scale: 2)
        #expect(point.lower.value == .one)
        #expect(point.upper.value == .one)
        #expect(!point.lower.wasRounded && !point.upper.wasRounded)
    }

    @Test("Money interval scale cannot exceed the currency precision")
    func moneyIntervalScale() throws {
        let third = try ExactRational(numerator: .one, denominator: ExactDecimal("3"))
        func interval(_ unit: NumericUnit) throws -> QuantityInterval {
            try QuantityInterval(
                lower: ExactQuantity(value: third, unit: unit), upper: ExactQuantity(value: .one, unit: unit))
        }
        let yen = try Currency(code: "JPY", minorUnits: 0)
        #expect(try interval(.money(.eur)).quantizedOutward(scale: 2).lower.value == (try ExactDecimal("0.33")))
        #expect(try interval(.money(.eur)).quantizedOutward(scale: 0).lower.value == .zero)
        #expect(try interval(.money(yen)).quantizedOutward(scale: 0).upper.value == .one)
        for (unit, scale) in [(NumericUnit.money(.eur), 3), (.money(yen), 2)] {
            #expect(throws: DomainValidationError.outOfRange("interval scale")) {
                try interval(unit).quantizedOutward(scale: scale)
            }
        }
        let count = try NumericUnit.count(CountUnit(identifier: "item"))
        #expect(try interval(count).quantizedOutward(scale: 30).lower.wasRounded)
        let unit = try QuantityInterval(
            lower: ExactQuantity(value: .zero, unit: count), upper: ExactQuantity(value: .one, unit: count))
        #expect(try unit.quantizedOutward(scale: 127).upper.value == .one)
        #expect(throws: DomainValidationError.outOfRange("decimal scale")) {
            try interval(count).quantizedOutward(scale: 128)
        }
    }

    @Test("Outward quantization preserves exact recurring interval containment")
    func outwardContainment() throws {
        let interval = try RationalInterval(
            lower: ExactRational(numerator: .one, denominator: ExactDecimal("6")),
            upper: ExactRational(numerator: ExactDecimal("5"), denominator: ExactDecimal("6"))
        )
        let rounded = try interval.quantizedOutward(scale: 2)
        #expect(rounded.lower.value == (try ExactDecimal("0.16")))
        #expect(rounded.upper.value == (try ExactDecimal("0.84")))
        #expect(rounded.basis == interval)
    }

    @Test("Reversed exact bounds cannot define an interval")
    func orderedBounds() throws {
        #expect(throws: DomainValidationError.invalidValue("reversed interval")) {
            try RationalInterval(lower: .one, upper: .zero)
        }
    }
}
