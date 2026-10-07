public struct QuantizedDecimal: Hashable, Sendable {
    public let value: ExactDecimal
    public let basis: ExactRational
    public let policy: DecimalQuantization
    public let wasRounded: Bool

}

extension ExactRational {
    public func quantized(using policy: DecimalQuantization) throws -> QuantizedDecimal {
        // Long division past the radix point: `numerator * 10^scale` is never built as an accepted magnitude.
        let denominator = representation.denominator
        var division = try representation.numerator.magnitude.quotientAndRemainder(dividingBy: denominator)
        var integer = division.quotient
        var fraction = UnsignedMagnitude.zero
        var remaining = policy.scale
        while remaining > 0 {
            let chunk = min(UnsignedMagnitude.digitsPerLimb, remaining)
            let next = division.remainder.scratchMultiplied(byPowerOfTen: chunk)
            division = try next.quotientAndRemainder(dividingBy: denominator)
            fraction = try fraction.scaledByPowerOfTen(chunk).adding(division.quotient)
            remaining -= chunk
        }
        let remainder = division.remainder
        let lastDigitIsEven = policy.scale == 0 ? integer.isEven : fraction.isEven
        if try shouldIncrement(remainder: remainder, lastDigitIsEven: lastDigitIsEven, rounding: policy.rounding) {
            fraction = try fraction.adding(.one)
            if fraction == (try UnsignedMagnitude.one.scaledByPowerOfTen(policy.scale)) {
                integer = try integer.adding(.one)
                fraction = .zero
            }
        }
        var decimal = integer.decimalString
        if policy.scale > 0 {
            let digits = fraction.decimalString
            decimal += "." + String(repeating: "0", count: policy.scale - digits.count) + digits
        }
        let result = try ExactDecimal((isNegative ? "-" : "") + decimal)
        return QuantizedDecimal(value: result, basis: self, policy: policy, wasRounded: !remainder.isZero)
    }

    private func shouldIncrement(
        remainder: UnsignedMagnitude, lastDigitIsEven: Bool, rounding: DecimalRounding
    ) throws -> Bool {
        guard !remainder.isZero else { return false }
        switch rounding {
        case .towardZero: return false
        case .awayFromZero: return true
        case .floor: return isNegative
        case .ceiling: return !isNegative
        case .halfEven:
            let complement = try representation.denominator.subtracting(remainder)
            return remainder > complement || (remainder == complement && !lastDigitIsEven)
        }
    }
}
