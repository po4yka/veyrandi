#if os(iOS)
    import Observation
    import SwiftUI

    @MainActor @Observable final class NativeOverviewChartMotion {
        private(set) var generation = 0
        private var consumed = 0

        func request() {
            generation += 1
        }

        func take() -> Bool {
            guard generation != consumed else { return false }
            consumed = generation
            return true
        }
    }

#endif
