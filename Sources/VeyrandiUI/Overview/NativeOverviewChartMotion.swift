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

    enum NativeOverviewMotion {
        static let stagger = Duration.milliseconds(18)
        static let medium = Duration.milliseconds(350)
        static let settle = Animation.timingCurve(0.22, 0.61, 0.36, 1, duration: 0.35)
        static let fade = Animation.easeInOut(duration: 0.2)
    }
#endif
