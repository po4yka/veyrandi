/// Signed integer coefficient and decimal scale of an `ExactDecimal`: value = coefficient / 10^scale.
/// Arithmetic here is exact. `ExactDecimal.init(_:)` is the only place that decides whether a result fits.
struct DecimalCoefficient: Sendable {
    let coefficient: SignedMagnitude
    let scale: Int

    init(coefficient: SignedMagnitude, scale: Int) {
        self.coefficient = coefficient
        self.scale = scale
    }

    init(_ decimal: ExactDecimal) {
        let string = decimal.canonicalString
        let unsigned = decimal.isNegative ? String(string.dropFirst()) : string
        let parts = unsigned.split(separator: ".", omittingEmptySubsequences: false)
        scale = parts.count == 2 ? parts[1].count : 0
        coefficient = SignedMagnitude(
            magnitude: UnsignedMagnitude(finiteDecimalDigits: parts.joined()), isNegative: decimal.isNegative)
    }

    func adding(_ other: Self) throws -> Self {
        let common = max(scale, other.scale)
        return Self(coefficient: try aligned(to: common).adding(other.aligned(to: common)), scale: common)
    }

    func multiplied(by other: Self) throws -> Self {
        Self(coefficient: try coefficient.multiplied(by: other.coefficient), scale: scale + other.scale)
    }

    func negated() -> Self { Self(coefficient: coefficient.negated(), scale: scale) }

    /// The value as a decimal, or the error that `ExactDecimal.init(_:)` reports for a result that does not fit.
    func decimal() throws -> ExactDecimal {
        var digits = coefficient.magnitude.decimalString
        if scale < 0 {
            digits += String(repeating: "0", count: -scale)
        } else if scale > 0 {
            if digits.count <= scale { digits = String(repeating: "0", count: scale - digits.count + 1) + digits }
            digits.insert(".", at: digits.index(digits.endIndex, offsetBy: -scale))
        }
        return try ExactDecimal((coefficient.isNegative ? "-" : "") + digits)
    }

    private func aligned(to target: Int) throws -> SignedMagnitude {
        SignedMagnitude(
            magnitude: try coefficient.magnitude.scaledByPowerOfTen(target - scale), isNegative: coefficient.isNegative)
    }
}
