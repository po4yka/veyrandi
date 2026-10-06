extension UnsignedMagnitude {
    func quotientAndRemainder(dividingBy divisor: Self) throws -> (quotient: Self, remainder: Self) {
        guard !divisor.isZero else { throw DomainValidationError.invalidValue("division by zero") }
        if self < divisor { return (.zero, self) }
        var remainder = Self.zero
        var quotient = [UInt32](repeating: 0, count: limbs.count)
        for index in limbs.indices.reversed() {
            remainder = try Self(checked: [limbs[index]] + remainder.limbs)
            let digit = Self.quotientDigit(divisor: divisor, remainder: remainder)
            quotient[index] = digit
            let product = try Self(checked: Self.productLimbs(divisor, digit: digit))
            remainder = try remainder.subtracting(product)
        }
        return (try Self(checked: quotient), remainder)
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

    private static func quotientDigit(divisor: Self, remainder: Self) -> UInt32 {
        var lower: UInt64 = 0
        var upper = Self.base
        while lower + 1 < upper {
            let middle = (lower + upper) / 2
            if productExceeds(divisor, digit: UInt32(middle), remainder: remainder) {
                upper = middle
            } else {
                lower = middle
            }
        }
        return UInt32(lower)
    }

    // Trial products use at most one extra scratch limb and do not become accepted magnitudes.
    private static func productExceeds(_ divisor: Self, digit: UInt32, remainder: Self) -> Bool {
        let product = productLimbs(divisor, digit: digit)
        if product.count != remainder.limbs.count { return product.count > remainder.limbs.count }
        for (left, right) in zip(product.reversed(), remainder.limbs.reversed()) where left != right {
            return left > right
        }
        return false
    }

    private static func productLimbs(_ magnitude: Self, digit: UInt32) -> [UInt32] {
        if digit == 0 { return [] }
        var carry: UInt64 = 0
        var result: [UInt32] = []
        for limb in magnitude.limbs {
            let value = UInt64(limb) * UInt64(digit) + carry
            result.append(UInt32(value % Self.base))
            carry = value / Self.base
        }
        if carry > 0 { result.append(UInt32(carry)) }
        return result
    }
}
