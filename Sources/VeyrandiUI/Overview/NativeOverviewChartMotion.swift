#if os(iOS)
    import Observation
    import SwiftUI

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

#endif
