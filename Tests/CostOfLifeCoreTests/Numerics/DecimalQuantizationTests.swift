import CostOfLifeCore
import Testing

@Suite("Single boundary decimal quantization")
struct DecimalQuantizationTests {
    @Test("An exact side of a recurring near tie survives single-step rounding")
    func recurringNearTie() throws {
        let tie = try ExactRational(ExactDecimal("1.005"))
        let epsilon = try ExactRational(
            numerator: .one,
            denominator: ExactDecimal("3" + String(repeating: "0", count: 40))
        )
        let below = try tie.subtracting(epsilon)
        let above = try tie.adding(epsilon)
        let policy = try DecimalQuantization(scale: 2)
        #expect(try below.quantized(using: policy).value == (try ExactDecimal("1.00")))
        #expect(try above.quantized(using: policy).value == (try ExactDecimal("1.01")))
        #expect(try below.negated().quantized(using: policy).value == (try ExactDecimal("-1.00")))
        #expect(try above.negated().quantized(using: policy).value == (try ExactDecimal("-1.01")))
        #expect(try below.compared(to: tie) == .orderedAscending)
        #expect(try above.compared(to: tie) == .orderedDescending)
    }

    @Test("Scale limits are explicit and exact outputs retain no-rounding evidence")
    func scaleAndRepresentation() throws {
        #expect(throws: DomainValidationError.outOfRange("decimal scale")) { try DecimalQuantization(scale: -1) }
        #expect(throws: DomainValidationError.outOfRange("decimal scale")) { try DecimalQuantization(scale: 128) }
        let exact = try ExactRational(ExactDecimal("12.50"))
        let result = try exact.quantized(using: DecimalQuantization(scale: 2))
        #expect(result.value == (try ExactDecimal("12.5")))
        #expect(!result.wasRounded)
        let tiny = try ExactRational(ExactDecimal("0." + String(repeating: "0", count: 126) + "1"))
        #expect(
            try tiny.quantized(using: DecimalQuantization(scale: 127)).value
                == ExactDecimal(
                    "0." + String(repeating: "0", count: 126) + "1"
                ))
        #expect(
            try ExactRational(numerator: ExactDecimal("5"), denominator: ExactDecimal("2"))
                .quantized(using: DecimalQuantization(scale: 0)).value == ExactDecimal("2"))
        let third = try ExactRational(numerator: .one, denominator: ExactDecimal("3"))
        #expect(throws: DomainValidationError.precisionLoss) {
            try third.quantized(using: DecimalQuantization(scale: 127))
        }
    }

    @Test(
        "Directed rounding keeps its signed direction",
        arguments: [
            ("-1", DecimalRounding.floor, "-0.13"), ("1", .ceiling, "0.13"),
            ("-1", .awayFromZero, "-0.13"), ("1", .awayFromZero, "0.13"),
            ("-1", .ceiling, "-0.12"), ("1", .floor, "0.12"), ("-1", .towardZero, "-0.12"),
        ])
    func directedRounding(numerator: String, mode: DecimalRounding, expected: String) throws {
        let basis = try ExactRational(numerator: ExactDecimal(numerator), denominator: ExactDecimal("8"))
        let result = try basis.quantized(using: DecimalQuantization(scale: 2, rounding: mode))
        #expect(result.value == (try ExactDecimal(expected)))
    }

    @Test(
        "Half-even quantizes exact recurring values and signed ties",
        arguments: [
            ("10", "3", "3.33"), ("1", "8", "0.12"), ("3", "8", "0.38"), ("-1", "8", "-0.12"),
        ])
    func exactHalfEven(numerator: String, denominator: String, expected: String) throws {
        let basis = try ExactRational(numerator: ExactDecimal(numerator), denominator: ExactDecimal(denominator))
        let policy = try DecimalQuantization(scale: 2)
        let result = try basis.quantized(using: policy)
        #expect(result.value == (try ExactDecimal(expected)))
        #expect(result.basis == basis)
        #expect(result.policy == policy)
        #expect(result.wasRounded)
    }
}
