#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    @MainActor
    struct NativeOverviewHiddenFlowTests {
        @Test func hiddenFlowHasATrackForEachPartAndDifference() {
            #expect(NativeOverviewFlowChart.hiddenTrackCount(parts: 5) == 6)
            #expect(NativeOverviewFlowChart.hiddenTrackCount(parts: 0) == 2)
        }
    }
#endif
