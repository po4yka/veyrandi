#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore
    @testable import VeyrandiUI

    @MainActor
    struct HeroFigureRollTests {
        @Test func anAmountRollsToItsValueAndAHiddenFigureDoesNot() throws {
            #expect(HeroFigure.rollValue(.amount(try Money("12.50", currency: .eur))) == 12.5)
            #expect(HeroFigure.rollValue(.hidden(.eur)) == nil)
        }
    }
#endif
