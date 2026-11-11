#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    /// The main budget leads Planning with a 14 pt bar, and only that bar plays the ink bleed (DESIGN.md §5, §10).
    struct NativeBudgetLeadBarTests {
        @Test func onlyTheLeadBarIsTallAndBleeds() {
            #expect(NativeBudgetBar.Style.lead.height == 14)
            #expect(NativeBudgetBar.Style.row.height == 8)
            #expect(NativeBudgetBar.Style.lead.bleeds)
            #expect(!NativeBudgetBar.Style.row.bleeds)
        }
    }
#endif
