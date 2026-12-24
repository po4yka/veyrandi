import CoreGraphics
import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeTripYear: Hashable, Sendable {
    struct Span: Hashable, Identifiable, Sendable {
        let id: UUID
        let start: Double
        let end: Double

        func holds(_ place: Double) -> Bool { start <= place && place <= end }
    }

    let months: [FinancialDate]
    let ticks: [Double]
    let today: Double
    let spans: [Span]

    init?(_ trips: [NativeOverviewTrip], today: FinancialDate) {
        let first = today.year * 12 + today.month - 1 - 5
        let bounds = (0...12).compactMap { offset in
            FinancialDate.ifValid(year: (first + offset) / 12, month: (first + offset) % 12 + 1, day: 1)
        }
        guard bounds.count == 13, let start = bounds.first, let end = bounds.last else { return nil }
        let whole = Double(start.days(to: end))
        let place = { (date: FinancialDate, after: Int) in Double(start.days(to: date) + after) / whole }
        months = Array(bounds.dropLast())
        ticks = months.map { place($0, 0) }
        self.today = place(today, 0) + 0.5 / whole
        spans = trips.compactMap { trip in
            let dates = trip.definition.dates
            guard dates.end >= start, dates.start < end else { return nil }
            return .init(id: trip.id, start: max(0, place(dates.start, 0)), end: min(1, place(dates.end, 1)))
        }
    }

    func arc(_ span: Span, width: CGFloat, rise: CGFloat) -> CGRect {
        let length = max(12, width * (span.end - span.start))
        let height = min(rise, 10 + length / 3)
        return CGRect(x: min(width * span.start, width - length), y: rise - height, width: length, height: height)
    }

    func passed(_ span: Span) -> Double {
        guard span.end > span.start else { return today >= span.end ? 1 : 0 }
        return min(max((today - span.start) / (span.end - span.start), 0), 1)
    }

    func head(width: CGFloat, rise: CGFloat) -> (place: CGFloat, lift: CGFloat) {
        spans.filter { $0.holds(today) }.map { span in
            let frame = arc(span, width: width, rise: rise)
            let share = passed(span)
            let turn = 0.5 - sin(asin(1 - 2 * share) / 3)
            return (frame.minX + frame.width * share, frame.height * 4 * turn * (1 - turn))
        }
        .max { $0.1 < $1.1 } ?? (width * today, 0)
    }
}
