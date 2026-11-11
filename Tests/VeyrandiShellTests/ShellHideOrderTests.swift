#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    /// Hide reaches the system surfaces before the screen changes (DESIGN.md section 12).
    @MainActor
    struct ShellHideOrderTests {
        @Test func theSurfacesHideBeforeTheFlagChanges() {
            let state = makeShellState()
            var flagAtHide: [Bool] = []
            state.willHideAmounts = { flagAtHide.append(state.amountsHidden) }
            state.setAmountsHidden(true)
            state.setAmountsHidden(true)
            state.setAmountsHidden(false)
            #expect(flagAtHide == [false])
            #expect(state.amountsHidden == false)
        }
    }
#endif
