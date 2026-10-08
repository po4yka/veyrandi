struct SignedMagnitude: Hashable, Sendable {
    let magnitude: UnsignedMagnitude
    let isNegative: Bool

    init(magnitude: UnsignedMagnitude, isNegative: Bool) {
        self.magnitude = magnitude
        self.isNegative = !magnitude.isZero && isNegative
    }

    var decimalString: String { (isNegative ? "-" : "") + magnitude.decimalString }
    func negated() -> Self { Self(magnitude: magnitude, isNegative: !isNegative) }

    func adding(_ other: Self) throws -> Self {
        if isNegative == other.isNegative {
            return Self(magnitude: try magnitude.adding(other.magnitude), isNegative: isNegative)
        }
        let leftIsLarger = magnitude >= other.magnitude
        let difference =
            try leftIsLarger ? magnitude.subtracting(other.magnitude) : other.magnitude.subtracting(magnitude)
        return Self(magnitude: difference, isNegative: leftIsLarger ? isNegative : other.isNegative)
    }

    func multiplied(by other: Self) throws -> Self {
        Self(magnitude: try magnitude.multiplied(by: other.magnitude), isNegative: isNegative != other.isNegative)
    }
}

struct RationalRepresentation: Hashable, Sendable {
    let numerator: SignedMagnitude
    let denominator: UnsignedMagnitude

    init(_ decimal: ExactDecimal) {
        let string = decimal.canonicalString
        let unsigned = decimal.isNegative ? String(string.dropFirst()) : string
        let parts = unsigned.split(separator: ".")
        let places = parts.count == 2 ? parts[1].count : 0
        // All validated finite Decimal values fit the larger rational representation.
        var coefficient = Self.finiteMagnitude(parts.joined())
        var divisor = Self.finiteMagnitude("1" + String(repeating: "0", count: places))
        for prime: UInt32 in [2, 5] {
            while Self.canCancel(coefficient, divisor, by: prime) {
                coefficient = coefficient.divided(bySmall: prime).quotient
                divisor = divisor.divided(bySmall: prime).quotient
            }
        }
        numerator = SignedMagnitude(magnitude: coefficient, isNegative: decimal.isNegative)
        denominator = divisor
    }

    init(numerator: SignedMagnitude, denominator: UnsignedMagnitude) {
        assert(!denominator.isZero, "a rational denominator is never zero")
        self.numerator = numerator
        self.denominator = denominator
    }

    func reduced() throws -> Self {
        if numerator.magnitude.isZero { return Self(.zero) }
        let common = try UnsignedMagnitude.greatestCommonDivisor(numerator.magnitude, denominator)
        return Self(
            numerator: SignedMagnitude(
                magnitude: try numerator.magnitude.dividedExactly(by: common), isNegative: numerator.isNegative),
            denominator: try denominator.dividedExactly(by: common)
        )
    }

    private static func canCancel(
        _ numerator: UnsignedMagnitude, _ denominator: UnsignedMagnitude, by prime: UInt32
    ) -> Bool {
        numerator.divided(bySmall: prime).remainder == 0 && denominator.divided(bySmall: prime).remainder == 0
    }

    private static func finiteMagnitude(_ digits: String) -> UnsignedMagnitude {
        // This conversion has no lossy or oversized input: ExactDecimal owns its finite grammar and bounds.
        // A separate unchecked finite conversion keeps the public decimal-to-rational initializer total.
        UnsignedMagnitude(finiteDecimalDigits: digits)
    }
}
