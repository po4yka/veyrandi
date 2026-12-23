import Foundation
import SwiftUI
import Testing
import VeyrandiCore
@testable import VeyrandiUI

private func text(_ parts: AttributedString, _ role: HeroRole) -> String {
    parts.runs.filter { $0[HeroRoleAttribute.self] == role }.map { String(parts[$0.range].characters) }.joined()
}

@Suite("Hero figure parts")
struct HeroFigurePartsTests {
    @Test(
        "Pinned currency precision retains valid amounts and their sign",
        arguments: [
            ("MGA", "123.45", "+MGA\u{00A0}123.45", "+123,45\u{00A0}MGA"),
            ("MGA", "0.01", "+MGA\u{00A0}0.01", "+0,01\u{00A0}MGA"),
            ("MGA", "-0.01", "−MGA\u{00A0}0.01", "−0,01\u{00A0}MGA"),
            ("MGA", "0", "MGA\u{00A0}0.00", "0,00\u{00A0}MGA"),
            ("JPY", "123", "+JP¥123", "+123\u{00A0}¥"),
            ("EUR", "123.45", "+€123.45", "+123,45\u{00A0}€"),
            ("KWD", "123.456", "+KWD\u{00A0}123.456", "+123,456\u{00A0}KWD"),
        ]
    )
    func pinnedPrecision(code: String, amount: String, english: String, russian: String) throws {
        let money = try Money(amount, currency: Currency(code: code))
        try money.requireEntryPrecision()
        #expect(String(HeroFigure.parts(for: .amount(money), locale: Fixture.english).characters) == english)
        #expect(String(HeroFigure.parts(for: .amount(money), locale: Fixture.russian).characters) == russian)
        for locale in [Fixture.english, Fixture.russian] {
            let hidden = String(HeroFigure.parts(for: .hidden(money.currency), locale: locale).characters)
            #expect(hidden.contains("••••"))
            #expect(!hidden.contains { $0.isNumber || $0 == "+" || $0 == "−" })
        }
    }

    @Test("A positive Difference in English keeps the sign at the digit role")
    func positiveEnglish() throws {
        let parts = HeroFigure.parts(for: .amount(try Fixture.eur("2031.78")), locale: Fixture.english)
        #expect(String(parts.characters) == "+€2,031.78")
        #expect(text(parts, .symbol) == "€")
        #expect(text(parts, .figure) == "+2,031.78")
    }

    @Test("A negative Difference in Russian uses U+2212 and a no-break space before the symbol")
    func negativeRussian() throws {
        let parts = HeroFigure.parts(for: .amount(try Fixture.eur("-412.33")), locale: Fixture.russian)
        #expect(String(parts.characters) == "\u{2212}412,33\u{00A0}€")
        #expect(text(parts, .symbol) == "\u{00A0}€")
        #expect(text(parts, .figure) == "\u{2212}412,33")
    }

    @Test("A negative Difference in English puts U+2212 before the symbol")
    func negativeEnglish() throws {
        let parts = HeroFigure.parts(for: .amount(try Fixture.eur("-412.33")), locale: Fixture.english)
        #expect(String(parts.characters) == "\u{2212}€412.33")
    }

    @Test("A level, such as net worth, has no plus sign and keeps U+2212 when negative")
    func level() throws {
        let positive = HeroFigure.parts(for: .amount(try Fixture.eur("11059")), locale: Fixture.english, signed: false)
        let negative = HeroFigure.parts(
            for: .amount(try Fixture.eur("-412.33")), locale: Fixture.english, signed: false)
        #expect(String(positive.characters) == "€11,059.00")
        #expect(String(negative.characters) == "\u{2212}€412.33")
    }

    @Test("Zero has no sign")
    func zero() throws {
        let parts = HeroFigure.parts(for: .amount(try Fixture.eur("0.00")), locale: Fixture.english)
        #expect(String(parts.characters) == "€0.00")
    }

    @Test(
        "Hidden mode keeps the symbol in locale order and shows four dots, no sign, and no digit",
        arguments: [(Fixture.english, "€••••"), (Fixture.russian, "••••\u{00A0}€")]
    )
    func hidden(locale: Locale, expected: String) {
        let parts = HeroFigure.parts(for: .hidden(Fixture.euro), locale: locale)
        #expect(String(parts.characters) == expected)
        #expect(text(parts, .figure) == "••••")
    }

    @Test("Every run has a role")
    func everyRunHasARole() throws {
        let parts = HeroFigure.parts(for: .amount(try Fixture.eur("-9876543.21")), locale: Fixture.russian)
        #expect(!parts.characters.isEmpty)
        #expect(parts.runs.allSatisfy { $0[HeroRoleAttribute.self] != nil })
    }
}

@Suite("Hero figure view")
@MainActor
struct HeroFigureViewTests {
    private func width(_ amount: String) throws -> Int {
        let view = HeroFigure(.amount(try Fixture.eur(amount))).fixedSize().environment(\.locale, Fixture.english)
        return ImageRenderer(content: view).cgImage?.width ?? 0
    }

    @Test("Tabular digits give the same width to 1111.11 and 8888.88")
    func tabularDigits() throws {
        let ones = try width("1111.11")
        let eights = try width("8888.88")
        #expect(ones > 0)
        #expect(ones == eights)
    }
}

@Test("A hero tracks its digits and keeps the sign and the currency at 0")
@MainActor
func heroTracksDigitsOnly() throws {
    let money = try Money("-234.50", currency: Currency(code: "EUR"))
    let parts = HeroFigure.parts(for: .amount(money), locale: Fixture.russian)
    let styled = HeroFigure.styled(parts, size: .lead, scale: 1, locale: Locale(identifier: "en"))
    var tracked = "", untracked = ""
    for run in styled.runs {
        let text = String(styled[run.range].characters)
        if run.tracking == 0 { untracked += text } else { tracked += text }
    }
    #expect(tracked == "234,50")
    #expect(untracked == "\u{2212}\u{00A0}€")
}
