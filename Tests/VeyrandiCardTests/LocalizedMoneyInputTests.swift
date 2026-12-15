import Foundation
import Testing
import VeyrandiCore
import VeyrandiPresentation

@Suite("Native exact amount entry")
struct LocalizedMoneyInputTests {
    @Test func amountTextOnlyFollowsAccountsWithTheSameCurrency() throws {
        let yen = try Currency(code: "JPY")
        #expect(LocalizedMoneyInput.retained("100", from: .eur, to: yen).isEmpty)
        #expect(LocalizedMoneyInput.retained("100", from: yen, to: .eur).isEmpty)
        #expect(LocalizedMoneyInput.retained("5,50", from: .eur, to: .usd).isEmpty)
        #expect(LocalizedMoneyInput.retained("100,00", from: .eur, to: .eur) == "100,00")
        #expect(LocalizedMoneyInput.retained("100", from: .eur, to: nil).isEmpty)
    }

    @Test("Russian decimal separator is exact")
    func russianDecimal() throws {
        let value = try LocalizedMoneyInput.parse("1234,56", currency: .eur, locale: Locale(identifier: "ru_RU"))
        let expected = try Money("1234.56", currency: .eur)
        #expect(value == expected)
    }

    @Test(
        "Locale grouping is checked before exact construction",
        arguments: [
            ("en_US", "1,234.56", "1234.56"), ("en_US", "1234.56", "1234.56"),
            ("ru_RU", "1 234,56", "1234.56"), ("ru_RU", "1\u{00A0}234,56", "1234.56"),
            ("ru_RU", "1\u{202F}234,56", "1234.56"), ("ru_RU", "−1 234,56", "-1234.56"),
            ("en_US", "0", "0"), ("ru_RU", "001,20", "1.2"),
        ])
    func accepted(locale: String, input: String, expected: String) throws {
        let result = try LocalizedMoneyInput.parse(input, currency: .eur, locale: Locale(identifier: locale))
        #expect(result == (try Money(expected, currency: .eur)))
    }

    @Test(
        "Ambiguous locale forms retain the draft rather than changing magnitude",
        arguments: [
            ("ru_RU", "1234.56"), ("ru_RU", "1,234.56"), ("en_US", "1234,56"),
            ("en_US", "1.234,56"), ("en_US", "12,34.56"), ("ru_RU", "12 34,56"),
            ("en_US", "1.230"), ("ru_RU", "1,230"), ("en_US", ""), ("en_US", "1."),
            ("ru_RU", "1,"), ("en_US", "1e3"), ("en_US", "+12.00"), ("en_US", "１２"),
        ])
    func rejected(locale: String, input: String) {
        #expect(throws: DomainValidationError.self) {
            try LocalizedMoneyInput.parse(input, currency: .eur, locale: Locale(identifier: locale))
        }
    }

    @Test(
        "The text of a saved amount parses back to the same amount", arguments: ["en_IN", "de_DE", "ru_RU", "en_US"])
    func prefillRoundTrip(locale identifier: String) throws {
        let locale = Locale(identifier: identifier)
        for amount in ["1234567.5", "0.05", "100000", "-1234.56"] {
            let money = try Money(amount, currency: .eur)
            let text = LocalizedMoneyInput.text(money, locale: locale)
            #expect(try LocalizedMoneyInput.parse(text, currency: .eur, locale: locale) == money)
        }
    }

    @Test("Fraction limits come from currency, not locale")
    func currencyPrecision() throws {
        let jpy = try Currency(code: "JPY")
        #expect(throws: DomainValidationError.self) {
            try LocalizedMoneyInput.parse("1.0", currency: jpy, locale: Locale(identifier: "en_US"))
        }
        let kwd = try Currency(code: "KWD")
        #expect(
            try LocalizedMoneyInput.parse("1,234", currency: kwd, locale: Locale(identifier: "ru_RU"))
                == Money("1.234", currency: kwd))
    }
}
