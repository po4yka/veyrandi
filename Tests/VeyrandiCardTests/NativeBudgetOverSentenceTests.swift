import SwiftUI
import Testing
import VeyrandiCore

@testable import VeyrandiUI

struct NativeBudgetOverSentenceTests {
    @Test func theSentenceNamesTheCategoryWithItsOwnGlyph() throws {
        let over = try Money("12.50", currency: .eur)
        let sentence = try #require(
            NativeBudgetOverSentence(
                categoryID: .init(), name: "Bus", icon: .bus, over: over, color: .red, hidden: false))
        #expect(sentence.chip.name == "Bus")
        #expect(sentence.chip.style.glyph == "bus")
        #expect(sentence.over == over)
    }

    @Test func hiddenAmountsRemoveTheSentenceAndItsChip() throws {
        let over = try Money("12.50", currency: .eur)
        #expect(
            NativeBudgetOverSentence(
                categoryID: .init(), name: "Bus", icon: .bus, over: over, color: .red, hidden: true) == nil)
    }
}
