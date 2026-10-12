public import Foundation

extension ExactRational {
    public func compared(to other: Self) throws -> ComparisonResult {
        if isNegative != other.isNegative { return isNegative ? .orderedAscending : .orderedDescending }
        let result = try Self.comparePositive(representation, other.representation)
        return isNegative ? Self.reversed(result) : result
    }

    private static func comparePositive(
        _ left: RationalRepresentation, _ right: RationalRepresentation
    ) throws -> ComparisonResult {
        var leftNumerator = left.numerator.magnitude
        var leftDenominator = left.denominator
        var rightNumerator = right.numerator.magnitude
        var rightDenominator = right.denominator
        var reverse = false
        while true {
            let lhs = try leftNumerator.quotientAndRemainder(dividingBy: leftDenominator)
            let rhs = try rightNumerator.quotientAndRemainder(dividingBy: rightDenominator)
            let result = comparisonStep(lhs, rhs)
            if let result { return reverse ? reversed(result) : result }
            leftNumerator = leftDenominator
            leftDenominator = lhs.remainder
            rightNumerator = rightDenominator
            rightDenominator = rhs.remainder
            reverse.toggle()
        }
    }

    private static func comparisonStep(
        _ lhs: (quotient: UnsignedMagnitude, remainder: UnsignedMagnitude),
        _ rhs: (quotient: UnsignedMagnitude, remainder: UnsignedMagnitude)
    ) -> ComparisonResult? {
        if lhs.quotient != rhs.quotient {
            return lhs.quotient < rhs.quotient ? .orderedAscending : .orderedDescending
        }
        if lhs.remainder.isZero && rhs.remainder.isZero { return .orderedSame }
        if lhs.remainder.isZero { return .orderedAscending }
        if rhs.remainder.isZero { return .orderedDescending }
        return nil
    }

    private static func reversed(_ value: ComparisonResult) -> ComparisonResult {
        switch value {
        case .orderedAscending: .orderedDescending
        case .orderedSame: .orderedSame
        case .orderedDescending: .orderedAscending
        }
    }
}
