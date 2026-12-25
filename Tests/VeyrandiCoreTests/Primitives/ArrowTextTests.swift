import Foundation
import Testing
import VeyrandiCore

@Suite("An arrow between two values")
struct ArrowTextTests {
    @Test("It points from the first value to the second in the reading direction", arguments: AppLanguage.allCases)
    func direction(language: AppLanguage) {
        let text = ["Checking", "Savings"].joinedByArrow(in: language.locale)
        let isolated = "\u{2067}\u{2068}Checking\u{2069} ← \u{2068}Savings\u{2069}\u{2069}"
        #expect(text == ([.arabic, .hebrew].contains(language) ? isolated : "Checking → Savings"))
    }

    @Test("One value has no arrow", arguments: ["en", "ar", "he"])
    func oneValue(language: String) {
        #expect(["Checking"].joinedByArrow(in: Locale(identifier: language)) == "Checking")
    }
}
