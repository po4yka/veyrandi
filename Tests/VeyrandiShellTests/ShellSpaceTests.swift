import Foundation
import Testing

@testable import VeyrandiUI

@Suite("Shell space")
struct ShellSpaceTests {
    @Test(
        "The monogram is the first character of the name, with no change of case",
        arguments: [
            ("Personal", "P"),
            ("Личное", "Л"),
            ("home", "h"),
            ("Éva", "É"),
            ("E\u{0301}va", "E\u{0301}"),
        ]
    )
    func monogram(name: String, expected: String) {
        #expect(ShellSpace(name: name).monogram == expected)
    }

    @Test("An empty name gives an empty monogram")
    func emptyMonogram() {
        #expect(ShellSpace(name: "").monogram.isEmpty)
    }

    @Test(
        "The personal space takes its name from the catalog for the locale",
        arguments: [(englishLocale, "Personal"), (russianLocale, "Личное")]
    )
    func personalName(locale: Locale, expected: String) {
        #expect(ShellSpace.personal(locale: locale).name == expected)
    }
}
