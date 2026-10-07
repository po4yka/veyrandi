struct UnsignedMagnitude: Hashable, Comparable, Sendable {
    static let base: UInt64 = 1_000_000_000
    static let maximumDigits = 4096
    static let digitsPerLimb = 9
    let limbs: [UInt32]

    static let zero = Self(unchecked: [])
    static let one = Self(unchecked: [1])

    init(finiteDecimalDigits: String) {
        let digits = Array(finiteDecimalDigits.utf8)
        var values: [UInt32] = []
        var end = digits.count
        while end > 0 {
            let start = max(0, end - 9)
            var value: UInt32 = 0
            for digit in digits[start..<end] { value = value * 10 + UInt32(digit - 48) }
            values.append(value)
            end = start
        }
        self.init(unchecked: values)
    }

    init(decimalDigits: String) throws {
        var values: [UInt32] = []
        var end = decimalDigits.endIndex
        while end > decimalDigits.startIndex {
            let start =
                decimalDigits.index(end, offsetBy: -9, limitedBy: decimalDigits.startIndex)
                ?? decimalDigits.startIndex
            guard let value = UInt32(decimalDigits[start..<end]) else {
                throw DomainValidationError.invalidValue("integer digits")
            }
            values.append(value)
            end = start
        }
        try self.init(checked: values)
    }

    init(checked values: [UInt32]) throws {
        self.init(unchecked: values)
        guard decimalDigitCount <= Self.maximumDigits else {
            throw DomainValidationError.outOfRange("rational representation")
        }
    }

    init(unchecked values: [UInt32]) {
        var normalized = values
        while normalized.last == 0 { normalized.removeLast() }
        limbs = normalized
    }

    var isZero: Bool { limbs.isEmpty }
    var isEven: Bool { (limbs.first ?? 0) % 2 == 0 }
    func divided(bySmall divisor: UInt32) -> (quotient: Self, remainder: UInt32) {
        var result = [UInt32](repeating: 0, count: limbs.count)
        var remainder: UInt64 = 0
        for index in limbs.indices.reversed() {
            let value = remainder * Self.base + UInt64(limbs[index])
            result[index] = UInt32(value / UInt64(divisor))
            remainder = value % UInt64(divisor)
        }
        return (Self(unchecked: result), UInt32(remainder))
    }

    /// Number of decimal digits in `decimalString`, computed from the limbs without building the string.
    var decimalDigitCount: Int {
        guard var top = limbs.last else { return 1 }
        var digits = 1
        while top >= 10 {
            top /= 10
            digits += 1
        }
        return (limbs.count - 1) * Self.digitsPerLimb + digits
    }

    var decimalString: String {
        guard let last = limbs.last else { return "0" }
        return String(last)
            + limbs.dropLast().reversed().map {
                let digits = String($0)
                return String(repeating: "0", count: 9 - digits.count) + digits
            }.joined()
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.limbs.count != rhs.limbs.count { return lhs.limbs.count < rhs.limbs.count }
        for (left, right) in zip(lhs.limbs.reversed(), rhs.limbs.reversed()) where left != right {
            return left < right
        }
        return false
    }

    func adding(_ other: Self) throws -> Self {
        var result: [UInt32] = []
        var carry: UInt64 = 0
        for index in 0..<max(limbs.count, other.limbs.count) {
            let left = index < limbs.count ? UInt64(limbs[index]) : 0
            let right = index < other.limbs.count ? UInt64(other.limbs[index]) : 0
            let total = left + right + carry
            result.append(UInt32(total % Self.base))
            carry = total / Self.base
        }
        if carry > 0 { result.append(UInt32(carry)) }
        return try Self(checked: result)
    }

    func subtracting(_ other: Self) throws -> Self {
        guard self >= other else { throw DomainValidationError.invalidValue("unsigned subtraction") }
        var result: [UInt32] = []
        var borrow: Int64 = 0
        for index in limbs.indices {
            let right = index < other.limbs.count ? Int64(other.limbs[index]) : 0
            var value = Int64(limbs[index]) - right - borrow
            borrow = value < 0 ? 1 : 0
            if value < 0 { value += Int64(Self.base) }
            result.append(UInt32(value))
        }
        return try Self(checked: result)
    }

    func multiplied(by other: Self) throws -> Self {
        if isZero || other.isZero { return .zero }
        guard decimalDigitCount + other.decimalDigitCount - 1 <= Self.maximumDigits else {
            throw DomainValidationError.outOfRange("rational representation")
        }
        var result = [UInt32](repeating: 0, count: limbs.count + other.limbs.count)
        for left in limbs.indices {
            var carry: UInt64 = 0
            for right in other.limbs.indices {
                let index = left + right
                let value = UInt64(limbs[left]) * UInt64(other.limbs[right]) + UInt64(result[index]) + carry
                result[index] = UInt32(value % Self.base)
                carry = value / Self.base
            }
            result[left + other.limbs.count] = UInt32(carry)
        }
        return try Self(checked: result)
    }

    /// Multiplies by 10^exponent for at most `digitsPerLimb` digits. The result is scratch: it is not range checked.
    func scratchMultiplied(byPowerOfTen exponent: Int) -> Self {
        var factor: UInt64 = 1
        for _ in 0..<exponent { factor *= 10 }
        var carry: UInt64 = 0
        var result: [UInt32] = []
        for limb in limbs {
            let value = UInt64(limb) * factor + carry
            result.append(UInt32(value % Self.base))
            carry = value / Self.base
        }
        if carry > 0 { result.append(UInt32(carry)) }
        return Self(unchecked: result)
    }

    func scaledByPowerOfTen(_ exponent: Int) throws -> Self {
        guard exponent >= 0, exponent <= Self.maximumDigits else {
            throw DomainValidationError.outOfRange("rational representation")
        }
        if isZero { return .zero }
        guard decimalDigitCount + exponent <= Self.maximumDigits else {
            throw DomainValidationError.outOfRange("rational representation")
        }
        return try Self(decimalDigits: decimalString + String(repeating: "0", count: exponent))
    }
}
