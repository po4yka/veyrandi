#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    struct NativeOverviewShareStripLabelTests {
        @Test func theLeadingSegmentHoldsItsLabelFromNinetyPoints() {
            #expect(NativeOverviewShareStrip.showsLabel(segmentWidth: 90))
            #expect(!NativeOverviewShareStrip.showsLabel(segmentWidth: 89.5))
        }
    }
#endif
