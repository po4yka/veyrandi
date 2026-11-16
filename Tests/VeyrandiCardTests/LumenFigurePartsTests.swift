import Foundation
import SwiftUI
import Testing
import VeyrandiCore
@testable import VeyrandiUI

private func text(_ parts: AttributedString, _ role: LumenFigureRole) -> String {
    parts.runs.filter { $0[LumenFigureRoleAttribute.self] == role }.map { String(parts[$0.range].characters) }
        .joined()
}

@Suite("Lumen figure parts")
struct LumenFigurePartsTests {
    @Test(
        "The full text equals the hero figure text in each locale",
        arguments: [
            ("EUR", "2031.78"), ("EUR", "-2031.78"), ("EUR", "0"), ("JPY", "123"), ("KWD", "123.456"),
            ("MGA", "-0.01"),
        ]
    )
    func sameTextAsHeroFigure(code: String, amount: String) throws {
        let money = try Money(amount, currency: Currency(code: code))
        for locale in [Fixture.english, Fixture.russian] {
            let lumen = LumenFigureParts.parts(
                money, currency: money.currency, hidden: false, signed: true, locale: locale)
            #expect(
                String(lumen.characters) == String(HeroFigure.parts(for: .amount(money), locale: locale).characters))
        }
    }

    @Test("English splits the whole part, the minor units, and the symbol")
    func englishRoles() throws {
        let parts = LumenFigureParts.parts(
            try Fixture.eur("2031.78"), currency: try Currency(code: "EUR"), hidden: false, signed: true,
            locale: Fixture.english)
        #expect(text(parts, .whole) == "+2,031")
        #expect(text(parts, .minor) == ".78")
        #expect(text(parts, .symbol) == "€")
    }

    @Test("Russian keeps U+2212 in the whole part and the decimal comma with the minor units")
    func russianRoles() throws {
        let parts = LumenFigureParts.parts(
            try Fixture.eur("-2031.78"), currency: try Currency(code: "EUR"), hidden: false, signed: true,
            locale: Fixture.russian)
        #expect(text(parts, .whole).hasPrefix("\u{2212}2"))
        #expect(text(parts, .whole).hasSuffix("031"))
        #expect(text(parts, .minor) == ",78")
        #expect(text(parts, .symbol).contains("€"))
    }

    @Test("A currency without minor units has no minor part")
    func noMinorUnits() throws {
        let yen = try Currency(code: "JPY")
        let parts = LumenFigureParts.parts(
            try Money("123", currency: yen), currency: yen, hidden: false, signed: false, locale: Fixture.english)
        #expect(text(parts, .minor).isEmpty)
        #expect(text(parts, .whole) == "123")
    }

    @Test("Hidden amounts show the symbol and dots, with no digit or sign")
    func hidden() throws {
        let euro = try Currency(code: "EUR")
        for locale in [Fixture.english, Fixture.russian] {
            let parts = LumenFigureParts.parts(
                try Fixture.eur("-2031.78"), currency: euro, hidden: true, signed: true, locale: locale)
            let shown = String(parts.characters)
            #expect(shown.contains("••••"))
            #expect(shown.contains("€"))
            #expect(!shown.contains { $0.isNumber || $0 == "+" || $0 == "\u{2212}" })
        }
    }
}
