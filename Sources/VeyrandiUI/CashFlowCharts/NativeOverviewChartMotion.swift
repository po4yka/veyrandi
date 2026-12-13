#if os(iOS)
    import Observation
    import SwiftUI
    import VeyrandiCore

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

    struct NativeOverviewChartReveal {
        private var pending = false
        private var shown: FinancialDateRange?

        @MainActor mutating func plays(
            _ chart: NativeOverviewChartMotion.Chart, motion: NativeOverviewChartMotion?, period: FinancialDateRange,
            allowed: Bool
        ) -> Bool {
            if motion?.take(chart) == true { pending = true }
            let waits = shown == period
            shown = period
            guard pending, !waits else { return false }
            pending = false
            return allowed
        }
    }

#endif
