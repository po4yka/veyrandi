import Foundation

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
    public static func allocate(_ amount: Money, shares: [WeightedShare]) throws -> [AllocatedShare] {
        try amount.requireEntryPrecision()
        guard !shares.isEmpty else { throw DomainValidationError.invalidValue("empty allocation") }
        guard Set(shares.map(\.recipientID)).count == shares.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let total = try shares.reduce(ExactDecimal.zero) { try $0.adding($1.weight) }
        let factor = try ExactDecimal("1" + String(repeating: "0", count: amount.currency.minorUnits))
        let magnitude = amount.isNegative ? try amount.amount.negated() : amount.amount
        let units = try magnitude.multiplied(by: factor)
        let parts = try shares.map { try AllocationRemainder.make(share: $0, units: units, total: total) }
        let floorTotal = try parts.reduce(ExactDecimal.zero) { try $0.adding($1.units) }
        let residual = try units.subtracting(floorTotal)
        guard let residualCount = Int(residual.canonicalString), (0..<shares.count).contains(residualCount) else {
            throw DomainValidationError.precisionLoss
        }
        let ordered = parts.sorted {
            if $0.remainder != $1.remainder { return $0.remainder > $1.remainder }
            return $0.recipientID.uuidString < $1.recipientID.uuidString
        }
        let recipients = Set(ordered.prefix(residualCount).map(\.recipientID))
        return try parts.map { part in
            let allocated = recipients.contains(part.recipientID) ? try part.units.adding(.one) : part.units
            let signed = amount.isNegative ? try allocated.negated() : allocated
            return AllocatedShare(
                recipientID: part.recipientID, amount: Money(try signed.divided(by: factor), currency: amount.currency)
            )
        }
    }
}
