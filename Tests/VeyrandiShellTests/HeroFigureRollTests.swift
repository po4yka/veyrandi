#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore
    @testable import VeyrandiUI

    /// Every headline figure rolls its changed digits; a hidden figure has no value to roll (DESIGN.md §10).
    @MainActor
    struct HeroFigureRollTests {
        @Test func anAmountRollsToItsValueAndAHiddenFigureDoesNot() throws {
            #expect(HeroFigure.rollValue(.amount(try Money("12.50", currency: .eur))) == 12.5)
            #expect(HeroFigure.rollValue(.hidden(.eur)) == nil)
        }
    }
#endif
