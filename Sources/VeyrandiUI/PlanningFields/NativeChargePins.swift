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
        let period = course.period
        let days = Double(period.start.days(to: period.end))
        let place = { (date: FinancialDate) in days > 0 ? Double(period.start.days(to: date)) / days : 0.5 }
        let amounts = charges.map { $0.amount.map { NativeChartValue.plotted($0.amount) } }
        let largest = amounts.compactMap(\.self).max() ?? 0
        let isLevel = hidden || Set(charges.compactMap(\.amount?.currency)).count > 1
        pins = zip(charges, amounts).enumerated().map { index, item in
            let whole = isLevel ? 0.6 : item.1.map { largest > 0 ? max(0, $0 / largest) : 0 } ?? 0.6
            return Pin(
                id: index - course.past.count, place: place(item.0.date),
                height: item.0.kind == .skipped ? 0.12 : whole, kind: item.0.kind, isKnown: hidden || item.1 != nil)
        }
        today = place(course.today)
        last = course.past.last.map { place($0.date) }
    }
}
