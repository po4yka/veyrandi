import VeyrandiApplication
import VeyrandiCore

struct NativeChargePins: Equatable, Sendable {
    struct Pin: Equatable, Identifiable, Sendable {
        let id: Int
        let place: Double
        let height: Double
        let kind: NativeChargeCourse.Kind
        let isKnown: Bool
    }

    let pins: [Pin]
    let today: Double
    let last: Double?

    init(_ course: NativeChargeCourse, hidden: Bool) {
        let charges = course.past + course.planned
        let first = min(charges.first?.date ?? course.today, course.today)
        let end = max(charges.last?.date ?? course.today, course.today)
        let days = Double(first.days(to: end))
        let place = { (date: FinancialDate) in days > 0 ? Double(first.days(to: date)) / days : 0.5 }
        let amounts = charges.map { $0.amount.map { NativeChartValue.plotted($0.amount) } }
        let largest = amounts.compactMap(\.self).max() ?? 0
        let isLevel = hidden || largest <= 0 || Set(charges.compactMap(\.amount?.currency)).count > 1
        pins = zip(charges, amounts).enumerated().map { index, item in
            let whole = isLevel ? 0.6 : item.1.map { max(0.2, $0 / largest) } ?? 0.6
            return Pin(
                id: index - course.past.count, place: place(item.0.date),
                height: item.0.kind == .skipped ? 0.12 : whole, kind: item.0.kind, isKnown: hidden || item.1 != nil)
        }
        today = place(course.today)
        last = course.past.last.map { place($0.date) }
    }
}
