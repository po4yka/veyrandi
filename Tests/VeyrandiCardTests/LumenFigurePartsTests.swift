import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiUI

/// The text of the runs with `role`; each no-break space becomes a plain space, so a result does not depend on the
/// space that the system format of a locale uses.
private func text(_ parts: AttributedString, _ role: LumenFigureRole) -> String {
    plain(
        parts.runs.filter { $0[LumenFigureRoleAttribute.self] == role }.map { String(parts[$0.range].characters) }
            .joined())
}

private func plain(_ text: String) -> String {
    text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
}

private let english = Locale(identifier: "en_US")

private func parts(
    _ amount: String, _ code: String, _ locale: Locale = english, signed: Bool = false, estimated: Bool = false
) throws -> AttributedString {
    let currency = try Currency(code: code)
    let figure = LumenFigureParts.parts(
        try Money(amount, currency: currency), currency: currency, hidden: false, signed: signed, locale: locale)
    return estimated ? LumenFigureParts.estimate(figure) : figure
}

private func hiddenParts(_ locale: Locale) throws -> AttributedString {
    let euro = try Currency(code: "EUR")
    return LumenFigureParts.parts(
        try Money("-2031.78", currency: euro), currency: euro, hidden: true, signed: true, locale: locale)
}

@Suite("Lumen figure parts")
struct LumenFigurePartsTests {
    /// The whole part, the minor units with their separator, the symbol, and the full text for each currency and
    /// language. The minor units come from the currency, and the locale sets the symbol position.
    @Test(
        "Each currency splits into the whole part, the minor units, and the symbol",
        arguments: [
            ("EUR", "en", "1,234", ".50", "€", "€1,234.50"),
            ("USD", "en", "1,234", ".50", "$", "$1,234.50"),
            ("RUB", "en", "1,234", ".50", "RUB ", "RUB 1,234.50"),
            ("EUR", "ru", "1 234", ",50", " €", "1 234,50 €"),
            ("USD", "ru", "1 234", ",50", " $", "1 234,50 $"),
            ("RUB", "ru", "1 234", ",50", " ₽", "1 234,50 ₽"),
            ("CHF", "en", "1,234", ".50", "CHF ", "CHF 1,234.50"),
        ]
    )
    func split(code: String, language: String, whole: String, minor: String, symbol: String, full: String) throws {
        let locale = language == "ru" ? Fixture.russian : english
        let figure = try parts("1234.5", code, locale)
        #expect(text(figure, .whole) == whole)
        #expect(text(figure, .minor) == minor)
        #expect(text(figure, .symbol) == symbol)
        #expect(plain(String(figure.characters)) == full)
    }

    @Test("A currency without minor units has no separator and no minor part", arguments: ["en", "ru"])
    func noMinorUnits(language: String) throws {
        let figure = try parts("1234", "JPY", language == "ru" ? Fixture.russian : english)
        #expect(text(figure, .minor).isEmpty)
        let separator: Character = language == "ru" ? "," : "."
        #expect(!String(figure.characters).contains(separator))
        #expect(text(figure, .whole) == (language == "ru" ? "1 234" : "1,234"))
    }

    @Test("A currency with three minor units shows all three", arguments: ["en", "ru"])
    func threeMinorUnits(language: String) throws {
        let figure = try parts("1.234", "KWD", language == "ru" ? Fixture.russian : english)
        #expect(text(figure, .minor) == (language == "ru" ? ",234" : ".234"))
        #expect(text(figure, .whole) == "1")
        #expect(text(figure, .symbol).contains("KWD"))
    }

    @Test("The sign of a negative difference is U+2212 in the whole part, at the size and ink of the digits")
    func negativeSign() throws {
        let english = try parts("-12.3", "EUR", signed: true)
        #expect(text(english, .whole) == "\u{2212}12")
        #expect(plain(String(english.characters)) == "\u{2212}€12.30")
        let russian = try parts("-12.3", "EUR", Fixture.russian, signed: true)
        #expect(text(russian, .whole) == "\u{2212}12")
        #expect(plain(String(russian.characters)) == "\u{2212}12,30 €")
        #expect(!String(russian.characters).contains("-"))
    }

    @Test("A positive difference has a plus sign; zero has no sign")
    func plusAndZero() throws {
        #expect(text(try parts("12.3", "EUR", signed: true), .whole) == "+12")
        let zero = try parts("0", "EUR", signed: true)
        #expect(plain(String(zero.characters)) == "€0.00")
        #expect(text(zero, .minor) == ".00")
    }

    @Test("An estimate starts with the mark and a no-break space in the small role", arguments: ["en", "ru"])
    func estimate(language: String) throws {
        let figure = try parts("66", "EUR", language == "ru" ? Fixture.russian : english, estimated: true)
        #expect(String(figure.characters).hasPrefix("≈\u{00A0}"))
        #expect(text(figure, .symbol).hasPrefix("≈ "))
        #expect(text(figure, .whole) == "66")
    }

    @Test("A very large value keeps every digit with the group separators")
    func largeValue() throws {
        let figure = try parts("987654321098.76", "EUR")
        #expect(text(figure, .whole) == "987,654,321,098")
        #expect(text(figure, .minor) == ".76")
    }

    @Test("Hidden amounts show the symbol and dots, with no digit or sign")
    func hidden() throws {
        for locale in [english, Fixture.russian] {
            let figure = try hiddenParts(locale)
            let shown = String(figure.characters)
            #expect(shown.contains("••••"))
            #expect(shown.contains("€"))
            #expect(!shown.contains { $0.isNumber || $0 == "+" || $0 == "\u{2212}" })
            #expect(text(figure, .whole) == "••••")
        }
    }

    @Test(
        "The hero figure takes its runs from the Lumen parts",
        arguments: [
            ("EUR", "2031.78"), ("EUR", "-2031.78"), ("EUR", "0"), ("JPY", "123"), ("KWD", "123.456"),
            ("MGA", "-0.01"),
        ]
    )
    func heroFigureUsesTheSameRuns(code: String, amount: String) throws {
        let money = try Money(amount, currency: Currency(code: code))
        for locale in [english, Fixture.russian] {
            let lumen = LumenFigureParts.parts(
                money, currency: money.currency, hidden: false, signed: true, locale: locale)
            let hero = HeroFigure.parts(for: .amount(money), locale: locale)
            #expect(String(lumen.characters) == String(hero.characters))
            let heroSymbol = hero.runs.filter { $0[HeroRoleAttribute.self] == .symbol }
                .map { String(hero[$0.range].characters) }.joined()
            #expect(plain(heroSymbol) == text(lumen, .symbol))
            #expect(hero.runs.allSatisfy { $0[LumenFigureRoleAttribute.self] == nil })
        }
    }
}
