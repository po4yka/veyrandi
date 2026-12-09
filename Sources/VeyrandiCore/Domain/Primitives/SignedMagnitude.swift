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
