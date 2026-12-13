public enum DecimalRounding: String, Hashable, Sendable {
    case halfEven, floor, ceiling, towardZero, awayFromZero
}

public struct DecimalQuantization: Hashable, Sendable {
    public let scale: Int
    public let rounding: DecimalRounding

    public init(scale: Int, rounding: DecimalRounding = .halfEven) throws {
        guard (0...127).contains(scale) else { throw DomainValidationError.outOfRange("decimal scale") }
        self.scale = scale
        self.rounding = rounding
    }

    init(catalogScale scale: Int, rounding: DecimalRounding = .halfEven) {
        self.scale = scale
        self.rounding = rounding
    }
}
