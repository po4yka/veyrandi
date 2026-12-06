import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeSubscriptionPriceTime {
    private struct Entry {
        let hours: Double
        let shown: String
        let spoken: String
    }

    private let axis: NativeChartTimeAxis
    private let entries: [FinancialDate: Entry]

    init?(steps: NativeSubscriptionPriceSteps, figures: FigureRenderer) {
        guard figures.basis != nil else { return nil }
        var entries: [FinancialDate: Entry] = [:]
        for step in steps.steps {
            let day = min(step.start, steps.today)
            guard let hours = figures.hours(step.amount, on: day),
                let text = figures.text(step.amount, on: day, as: .cost)
            else { return nil }
            entries[step.start] = Entry(hours: hours, shown: text.shown, spoken: text.spoken)
        }
        self.entries = entries
        axis = NativeChartTimeAxis(largest: entries.values.map(\.hours))
    }

    func plotted(_ step: NativeSubscriptionPriceStep) -> Double? {
        entries[step.start].map { axis.plotted($0.hours) }
    }

    func label(_ step: NativeSubscriptionPriceStep) -> String? { entries[step.start]?.shown }

    func spoken(_ step: NativeSubscriptionPriceStep) -> String? { entries[step.start]?.spoken }
}
