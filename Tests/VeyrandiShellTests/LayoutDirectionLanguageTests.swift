import Foundation
import SwiftUI
import Testing
import VeyrandiPresentation

@Suite("Layout direction of the interface language")
struct LayoutDirectionLanguageTests {
    @Test("The language sets the direction, and the region does not")
    func followsLanguage() {
        #expect(LayoutDirection(of: Locale(identifier: "ar_SA")) == .rightToLeft)
        #expect(LayoutDirection(of: Locale(identifier: "ar_US")) == .rightToLeft)
        #expect(LayoutDirection(of: Locale(identifier: "de_SA")) == .leftToRight)
    }
}
