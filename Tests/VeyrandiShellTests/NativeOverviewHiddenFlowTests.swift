#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    /// Hidden Flow keeps one neutral track for each part and one for Difference, at least two (DESIGN.md §5).
    @MainActor
    struct NativeOverviewHiddenFlowTests {
        @Test func hiddenFlowHasATrackForEachPartAndDifference() {
            #expect(NativeOverviewFlowChart.hiddenTrackCount(parts: 5) == 6)
            #expect(NativeOverviewFlowChart.hiddenTrackCount(parts: 0) == 2)
        }
    }
#endif
