#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    struct NativeBudgetLeadBarTests {
        @Test func onlyTheLeadBarIsTallAndBleeds() {
            #expect(NativeBudgetBar.Style.lead.height == 14)
            #expect(NativeBudgetBar.Style.row.height == 8)
            #expect(NativeBudgetBar.Style.lead.bleeds)
            #expect(!NativeBudgetBar.Style.row.bleeds)
        }
    }
#endif
