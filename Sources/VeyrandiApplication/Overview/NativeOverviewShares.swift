import Foundation
public import VeyrandiCore

extension NativeOverviewCategory {
    public static func inTime(
        _ categories: [Self], hours: [ExactRational]
    ) -> [(category: Self, hours: ExactRational)] {
        do {
            let full = try PercentageAllocation.allocate(hours, scale: 2)
            let compact = try PercentageAllocation.allocate(hours, scale: 0)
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
