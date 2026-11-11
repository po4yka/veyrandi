#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    /// The leading strip segment names its category only when the segment is at least 90 pt wide (DESIGN.md §5).
    struct NativeOverviewShareStripLabelTests {
        @Test func theLeadingSegmentHoldsItsLabelFromNinetyPoints() {
            #expect(NativeOverviewShareStrip.showsLabel(segmentWidth: 90))
            #expect(!NativeOverviewShareStrip.showsLabel(segmentWidth: 89.5))
        }
    }
#endif
