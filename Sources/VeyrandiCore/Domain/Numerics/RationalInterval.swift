import Foundation

public struct RationalInterval: Hashable, Sendable {
    public let lower: ExactRational
    public let upper: ExactRational

    public init(lower: ExactRational, upper: ExactRational) throws {
        guard try lower.compared(to: upper) != .orderedDescending else {
            throw DomainValidationError.invalidValue("reversed interval")
        }
        self.lower = lower
        self.upper = upper
    }

    public func quantizedOutward(scale: Int) throws -> QuantizedInterval {
        try QuantizedInterval(
            lower: lower.quantized(using: DecimalQuantization(scale: scale, rounding: .floor)),
            upper: upper.quantized(using: DecimalQuantization(scale: scale, rounding: .ceiling)), basis: self
        )
    }
}

public struct QuantizedInterval: Hashable, Sendable {
    public let lower: QuantizedDecimal
    public let upper: QuantizedDecimal
    public let basis: RationalInterval

}
