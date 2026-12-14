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
        guard figures.showsTime else { return nil }
        let block = steps.steps.map {
            FigureEntry($0.amount, on: min($0.start, steps.today), as: .cost, estimated: false)
        }
        guard let points = figures.plot(block) else { return nil }
        var entries: [FinancialDate: Entry] = [:]
        for (step, point) in zip(steps.steps, points) {
            entries[step.start] = Entry(hours: point.hours, shown: point.time.shown, spoken: point.time.spoken)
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
