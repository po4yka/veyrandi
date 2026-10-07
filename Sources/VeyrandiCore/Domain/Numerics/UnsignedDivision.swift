extension UnsignedMagnitude {
    /// Knuth Algorithm D in base 10^9. Division scratch values are not range checked, as the docs allow,
    /// so a divisor at the digit limit divides without a checked intermediate. The quotient is never longer
    /// than the dividend and the remainder is smaller than the divisor.
    func quotientAndRemainder(dividingBy divisor: Self) throws -> (quotient: Self, remainder: Self) {
        guard !divisor.isZero else { throw DomainValidationError.invalidValue("division by zero") }
        if self < divisor { return (.zero, self) }
        if divisor.limbs.count == 1 {
            let result = divided(bySmall: divisor.limbs[0])
            return (result.quotient, Self(unchecked: [result.remainder]))
        }
        // Normalize so the leading divisor limb is at least base / 2; the estimate is then off by at most two.
        let multiplier = UInt32(Self.base / (UInt64(divisor.limbs[divisor.limbs.count - 1]) + 1))
        let scaledDivisor = Self.limbs(of: divisor, multipliedBy: multiplier, extraLimb: false)
        var window = Self.limbs(of: self, multipliedBy: multiplier, extraLimb: true)
        let width = scaledDivisor.count
        var quotient = [UInt32](repeating: 0, count: window.count - width)
        for position in quotient.indices.reversed() {
            var estimate = Self.estimatedQuotientLimb(window, scaledDivisor, position: position)
            if Self.subtractMultiple(of: scaledDivisor, by: estimate, from: &window, position: position) {
                estimate -= 1
                Self.addBack(scaledDivisor, to: &window, position: position)
            }
            quotient[position] = UInt32(estimate)
        }
        let remainder = Self(unchecked: Array(window[0..<width])).divided(bySmall: multiplier).quotient
        return (Self(unchecked: quotient), remainder)
    }

    private static func limbs(of magnitude: Self, multipliedBy factor: UInt32, extraLimb: Bool) -> [UInt32] {
        var result: [UInt32] = []
        var carry: UInt64 = 0
        for limb in magnitude.limbs {
            let value = UInt64(limb) * UInt64(factor) + carry
            result.append(UInt32(value % base))
            carry = value / base
        }
        if extraLimb { result.append(UInt32(carry)) }
        return result
    }

    /// Estimates one quotient limb from the top limbs. The result exceeds the true limb by at most one.
    private static func estimatedQuotientLimb(_ window: [UInt32], _ divisor: [UInt32], position: Int) -> UInt64 {
        let width = divisor.count
        let leading = UInt64(divisor[width - 1])
        let second = UInt64(divisor[width - 2])
        let numerator = UInt64(window[position + width]) * base + UInt64(window[position + width - 1])
        var estimate = numerator / leading
        var rest = numerator % leading
        while estimate >= base || estimate * second > rest * base + UInt64(window[position + width - 2]) {
            estimate -= 1
            rest += leading
            if rest >= base { break }
        }
        return estimate
    }

    /// Subtracts `factor * divisor` from the window at `position`. Returns true when the result went negative.
    private static func subtractMultiple(
        of divisor: [UInt32], by factor: UInt64, from window: inout [UInt32], position: Int
    ) -> Bool {
        var borrow: Int64 = 0
        var carry: UInt64 = 0
        for offset in 0...divisor.count {
            let product = offset < divisor.count ? factor * UInt64(divisor[offset]) + carry : carry
            carry = product / base
            var value = Int64(window[position + offset]) - borrow - Int64(product % base)
            borrow = value < 0 ? 1 : 0
            if value < 0 { value += Int64(base) }
            window[position + offset] = UInt32(value)
        }
        return borrow != 0
    }

    private static func addBack(_ divisor: [UInt32], to window: inout [UInt32], position: Int) {
        var carry: UInt64 = 0
        for offset in 0..<divisor.count {
            let sum = UInt64(window[position + offset]) + UInt64(divisor[offset]) + carry
            window[position + offset] = UInt32(sum % base)
            carry = sum / base
        }
        let top = position + divisor.count
        window[top] = UInt32((UInt64(window[top]) + carry) % base)
    }

    func dividedExactly(by divisor: Self) throws -> Self {
        let result = try quotientAndRemainder(dividingBy: divisor)
        guard result.remainder.isZero else { throw DomainValidationError.precisionLoss }
        return result.quotient
    }

    static func greatestCommonDivisor(_ left: Self, _ right: Self) throws -> Self {
        var dividend = left
        var divisor = right
        while !divisor.isZero {
            let next = try dividend.quotientAndRemainder(dividingBy: divisor).remainder
            dividend = divisor
            divisor = next
        }
        return dividend
    }
}
