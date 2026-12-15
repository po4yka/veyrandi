import SwiftUI
import Testing

import VeyrandiPresentation
@testable import VeyrandiUI

@Suite("Hidden amounts environment value")
struct AmountsHiddenEnvironmentTests {
    @Test("A view outside the shell shows amounts")
    func defaultIsShown() {
        #expect(EnvironmentValues().amountsHidden == false)
    }

    @Test("A set value reads back", arguments: [true, false])
    func setValueReadsBack(hidden: Bool) {
        var values = EnvironmentValues()
        values.amountsHidden = hidden
        #expect(values.amountsHidden == hidden)
    }

    @Test("A copy of the values keeps its own value")
    func copyKeepsItsOwnValue() {
        var original = EnvironmentValues()
        original.amountsHidden = true
        var copy = original

        copy.amountsHidden = false

        #expect(original.amountsHidden)
        #expect(copy.amountsHidden == false)
    }
}
