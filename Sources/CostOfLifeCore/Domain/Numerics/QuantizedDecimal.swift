public struct QuantizedDecimal: Hashable, Sendable {
    public let value: ExactDecimal
    public let basis: ExactRational
    public let policy: DecimalQuantization
    public let wasRounded: Bool

}

extension ExactRational {
    public func quantized(using policy: DecimalQuantization) throws -> QuantizedDecimal {
        let scaled = try representation.numerator.magnitude.scaledByPowerOfTen(policy.scale)
        let division = try scaled.quotientAndRemainder(dividingBy: representation.denominator)
        var quotient = division.quotient
        if try shouldIncrement(quotient: quotient, remainder: division.remainder, rounding: policy.rounding) {
            quotient = try quotient.adding(.one)
        }
        let digits = quotient.decimalString
        let padded = String(repeating: "0", count: max(0, policy.scale + 1 - digits.count)) + digits
        let cut = padded.index(padded.endIndex, offsetBy: -policy.scale)
        let decimal = policy.scale == 0 ? padded : String(padded[..<cut]) + "." + String(padded[cut...])
        let result = try ExactDecimal((isNegative ? "-" : "") + decimal)
        return QuantizedDecimal(value: result, basis: self, policy: policy, wasRounded: !division.remainder.isZero)
    }

    private func shouldIncrement(
        quotient: UnsignedMagnitude, remainder: UnsignedMagnitude, rounding: DecimalRounding
    ) throws -> Bool {
        guard !remainder.isZero else { return false }
        switch rounding {
        case .towardZero: return false
        case .awayFromZero: return true
        case .floor: return isNegative
        case .ceiling: return !isNegative
        case .halfEven:
            let complement = try representation.denominator.subtracting(remainder)
            return remainder > complement || (remainder == complement && !quotient.isEven)
        }
    }
}
