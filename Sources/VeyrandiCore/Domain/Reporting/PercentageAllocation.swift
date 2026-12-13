import Foundation

public enum PercentageAllocation: Sendable {
    public static func allocate(_ weights: [ExactRational], scale: Int) throws -> [ExactDecimal]? {
        guard scale == 0 || scale == 2 else { throw DomainValidationError.outOfRange("percentage scale") }
        guard !weights.isEmpty, weights.allSatisfy({ !$0.isNegative }) else { return nil }
        let total = try weights.reduce(ExactRational.zero) { try $0.adding($1) }
        guard total.isPositive else { return nil }
        let units = try ExactRational(ExactDecimal(scale == 0 ? "100" : "10000"))
        let exact = try weights.map { try $0.divided(by: total).multiplied(by: units) }
        let floors = try exact.map { try $0.quantized(using: .init(scale: 0, rounding: .floor)).value }
        let floorSum = try floors.reduce(ExactDecimal.zero) { try $0.adding($1) }
        let remainder = try units.subtracting(ExactRational(floorSum)).quantized(using: .init(scale: 0)).value
        guard let count = Int(remainder.canonicalString), (0..<weights.count).contains(count) else {
            throw DomainValidationError.precisionLoss
        }
        let residues = try zip(exact, floors).map { try $0.subtracting(ExactRational($1)) }
        let ranked = try weights.indices.sorted {
            let order = try residues[$0].compared(to: residues[$1])
            return order == .orderedSame ? $0 < $1 : order == .orderedDescending
        }
        let rewarded = Set(ranked.prefix(count))
        let divisor = try ExactDecimal(scale == 0 ? "1" : "100")
        return try floors.indices.map {
            let value = try floors[$0].adding(rewarded.contains($0) ? .one : .zero)
            return try value.divided(by: divisor)
        }
    }
}
