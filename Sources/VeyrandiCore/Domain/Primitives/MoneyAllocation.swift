public import Foundation

public struct WeightedShare: Hashable, Sendable {
    public let recipientID: UUID
    public let weight: ExactDecimal

    public init(recipientID: UUID, weight: ExactDecimal) throws {
        guard weight.isPositive else { throw DomainValidationError.invalidValue("allocation weight") }
        self.recipientID = recipientID
        self.weight = weight
    }
}

public struct AllocatedShare: Hashable, Sendable {
    public let recipientID: UUID
    public let amount: Money

    public init(recipientID: UUID, amount: Money) {
        self.recipientID = recipientID
        self.amount = amount
    }
}

public enum MoneyAllocator {
    /// Splits `amount` by weight in whole minor units. Each share is the floor of its exact proportion, and the
    /// remaining units go to the largest remainders, then to the lowest recipient ID bytes. All arithmetic is on
    /// integers, so the weight digits do not limit the result.
    public static func allocate(_ amount: Money, shares: [WeightedShare]) throws -> [AllocatedShare] {
        try amount.requireEntryPrecision()
        guard !shares.isEmpty else { throw DomainValidationError.invalidValue("empty allocation") }
        guard Set(shares.map(\.recipientID)).count == shares.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let minorUnits = amount.currency.minorUnits
        let units = try integer(DecimalCoefficient(amount.amount), scale: minorUnits)
        let weights = shares.map { DecimalCoefficient($0.weight) }
        let weightScale = weights.map(\.scale).max() ?? 0
        let magnitudes = try weights.map { try integer($0, scale: weightScale) }
        let total = try magnitudes.reduce(UnsignedMagnitude.zero) { try $0.adding($1) }
        let parts = try magnitudes.map { try units.multiplied(by: $0).quotientAndRemainder(dividingBy: total) }
        let floorTotal = try parts.reduce(UnsignedMagnitude.zero) { try $0.adding($1.quotient) }
        guard let residualCount = Int(try units.subtracting(floorTotal).decimalString),
            (0..<shares.count).contains(residualCount)
        else { throw DomainValidationError.precisionLoss }
        let keys = shares.map { share in withUnsafeBytes(of: share.recipientID.uuid) { Array($0) } }
        let ordered = shares.indices.sorted {
            if parts[$0].remainder != parts[$1].remainder { return parts[$0].remainder > parts[$1].remainder }
            return keys[$0].lexicographicallyPrecedes(keys[$1])
        }
        let rewarded = Set(ordered.prefix(residualCount))
        return try shares.indices.map { index in
            let allocated = rewarded.contains(index) ? try parts[index].quotient.adding(.one) : parts[index].quotient
            let signed = SignedMagnitude(magnitude: allocated, isNegative: amount.isNegative)
            let share = try DecimalCoefficient(coefficient: signed, scale: minorUnits).decimal()
            return AllocatedShare(
                recipientID: shares[index].recipientID, amount: Money(share, currency: amount.currency))
        }
    }

    /// The absolute coefficient of `value` scaled to exactly `scale` decimal places.
    private static func integer(_ value: DecimalCoefficient, scale: Int) throws -> UnsignedMagnitude {
        try value.coefficient.magnitude.scaledByPowerOfTen(scale - value.scale)
    }
}
