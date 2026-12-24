import Foundation
import SwiftUI
import Testing
import VeyrandiPresentation

@Suite("Layout direction of the interface language")
struct LayoutDirectionLanguageTests {
    @Test("A chosen language sets the direction; the system language keeps its own")
    func followsChosenLanguage() {
        let english = Locale(identifier: "en_US")
        let arabic = Locale(identifier: "ar_SA")
        #expect(LayoutDirection.leftToRight.following(arabic, over: english) == .rightToLeft)
        #expect(LayoutDirection.rightToLeft.following(english, over: arabic) == .leftToRight)
        #expect(LayoutDirection.rightToLeft.following(arabic, over: arabic) == .rightToLeft)
    }
}
