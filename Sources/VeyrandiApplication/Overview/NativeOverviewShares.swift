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
    public static func inTime(
        _ categories: [Self], hours: [ExactRational]
    ) -> [(category: Self, hours: ExactRational)] {
        do {
            let full = try NativeOverviewShares.allocate(hours, scale: 2)
            let compact = try NativeOverviewShares.allocate(hours, scale: 0)
            let total = try hours.reduce(ExactRational.zero) { try $0.adding($1) }
            let order = try categories.indices.sorted { left, right in
                guard categories[left].isOther == categories[right].isOther else { return categories[right].isOther }
                var order = try hours[left].compared(to: hours[right])
                if order == .orderedSame {
                    order = try categories[left].amount.value.compared(to: categories[right].amount.value)
                }
                return order == .orderedSame ? left < right : order == .orderedDescending
            }
            return try order.map { index in
                let share = compact == nil ? nil : try hours[index].divided(by: total)
                return (categories[index].sharing(share, full?[index], compact?[index]), hours[index])
            }
        } catch {
            NativeFailureLog.record("time shares", error)
            return zip(categories, hours).map { ($0.sharing(nil, nil, nil), $1) }
        }
    }

    private func sharing(_ share: ExactRational?, _ percent: ExactDecimal?, _ compact: ExactDecimal?) -> Self {
        .init(
            categoryID: categoryID, isOther: isOther, name: name, amount: amount, share: share, percent: percent,
            compactPercent: compact, eventIDs: eventIDs, complete: complete, isEstimated: isEstimated, icon: icon,
            color: color)
    }
}
