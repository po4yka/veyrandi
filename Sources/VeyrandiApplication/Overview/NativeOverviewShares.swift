import Foundation
public import VeyrandiCore

public enum NativeOverviewShares {
    public static func allocate(_ weights: [ExactRational], scale: Int) throws -> [ExactDecimal]? {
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

extension NativeOverviewCategory {
    public static func inTime(_ categories: [Self], hours: [ExactRational?]) -> [Self] {
        let values = zip(categories, hours).compactMap { NativeLifeTime.follows($1, $0.amount.value) }
        let complete =
            hours.count == categories.count && values.count == categories.count && categories.allSatisfy(\.complete)
        do {
            let full = complete ? try NativeOverviewShares.allocate(values, scale: 2) : nil
            let compact = complete ? try NativeOverviewShares.allocate(values, scale: 0) : nil
            let total = try values.reduce(ExactRational.zero) { try $0.adding($1) }
            return try categories.indices.map { index in
                categories[index].sharing(
                    compact == nil ? nil : try values[index].divided(by: total), full?[index], compact?[index])
            }
        } catch {
            NativeFailureLog.record("time shares", error)
            return categories.map { $0.sharing(nil, nil, nil) }
        }
    }

    private func sharing(_ share: ExactRational?, _ percent: ExactDecimal?, _ compact: ExactDecimal?) -> Self {
        .init(
            categoryID: categoryID, isOther: isOther, name: name, amount: amount, share: share, percent: percent,
            compactPercent: compact, eventIDs: eventIDs, complete: complete, isEstimated: isEstimated, icon: icon,
            color: color)
    }
}
