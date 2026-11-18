#if os(iOS)
    import Observation
    import SwiftUI
    import VeyrandiCore

    /// One reveal request for each cash flow chart. A mode switch requests the chart that it shows; a period step
    /// requests both. The chart that is on screen takes its request once, so a first view, a screen visit, or a
    /// selection replays nothing.
    @MainActor @Observable final class NativeOverviewChartMotion {
        enum Chart: Hashable {
            case overTime
            case flow
        }

        private var generations: [Chart: Int] = [:]
        private var consumed: [Chart: Int] = [:]

        func request(_ charts: [Chart] = [.overTime, .flow]) {
            for chart in charts {
                generations[chart, default: 0] += 1
            }
        }

        func generation(of chart: Chart) -> Int {
            generations[chart, default: 0]
        }

        func take(_ chart: Chart) -> Bool {
            let generation = generation(of: chart)
            guard generation != consumed[chart, default: 0] else { return false }
            consumed[chart] = generation
            return true
        }
    }

    /// The entrance gate of one chart view. A period step requests the entrance before the values of the new
    /// period arrive, so the gate holds the request until the period of the chart changes. The entrance then plays
    /// once, on the values that it belongs to. A new chart view (a mode switch) plays its request at once.
    struct NativeOverviewChartReveal {
        private var pending = false
        private var shown: FinancialDateRange?

        /// True when the chart plays its entrance now. `allowed` is false for Reduce Motion, hidden amounts, and
        /// a chart form with no entrance; the request is then spent on the period that it waited for.
        @MainActor mutating func plays(
            _ chart: NativeOverviewChartMotion.Chart, motion: NativeOverviewChartMotion?, period: FinancialDateRange,
            allowed: Bool
        ) -> Bool {
            if motion?.take(chart) == true { pending = true }
            let waits = shown == period
            shown = period
            // The request waits for the new period first: `allowed` can depend on the values of the period.
            guard pending, !waits else { return false }
            pending = false
            return allowed
        }
    }

#endif
