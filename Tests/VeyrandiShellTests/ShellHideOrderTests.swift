#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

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
