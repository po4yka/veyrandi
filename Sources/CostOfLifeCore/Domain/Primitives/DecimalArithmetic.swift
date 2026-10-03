import Foundation

extension ExactDecimal {
    public func adding(_ other: Self) throws -> Self { try calculate(other, operation: .add) }
    public func subtracting(_ other: Self) throws -> Self { try calculate(other, operation: .subtract) }
    public func multiplied(by other: Self) throws -> Self { try calculate(other, operation: .multiply) }
    public func divided(by other: Self) throws -> Self { try calculate(other, operation: .divide) }
    public func negated() throws -> Self { try multiplied(by: Self(integer: -1)) }

    public func rounded(scale: Int) throws -> Self {
        guard (0...127).contains(scale) else { throw DomainValidationError.outOfRange("decimal scale") }
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, scale, .bankers)
        guard !result.isNaN else { throw DomainValidationError.outOfRange("rounded decimal") }
        return Self(value: result)
    }

    private enum Operation { case add, subtract, multiply, divide }

    private func calculate(_ other: Self, operation: Operation) throws -> Self {
        var lhs = value
        var rhs = other.value
        var result = Decimal()
        let status: Decimal.CalculationError
        switch operation {
        case .add: status = NSDecimalAdd(&result, &lhs, &rhs, .plain)
        case .subtract: status = NSDecimalSubtract(&result, &lhs, &rhs, .plain)
        case .multiply: status = NSDecimalMultiply(&result, &lhs, &rhs, .plain)
        case .divide: status = NSDecimalDivide(&result, &lhs, &rhs, .plain)
        }
        guard status == .noError, !result.isNaN else {
            if status == .lossOfPrecision { throw DomainValidationError.precisionLoss }
            throw DomainValidationError.outOfRange("decimal arithmetic")
        }
        let exact = Self(value: result)
        if case .divide = operation {
            let restored = try exact.calculate(other, operation: .multiply)
            guard restored == self else { throw DomainValidationError.precisionLoss }
        }
        return exact
    }
}
