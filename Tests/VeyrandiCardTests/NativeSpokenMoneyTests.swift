import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiUI

struct NativeSpokenMoneyTests {
    @Test(arguments: [
        ("en_US", "0", "EUR", false, "0.00 euros", "€0.00"),
        ("en_US_POSIX", "0", "EUR", true, "0.00 euros", "€\u{00A0}0.00"),
        ("en_US", "-12.34", "USD", true, "−12.34 US dollars", "−$12.34"),
        ("en_US", "12.34", "EUR", true, "+12.34 euros", "+€12.34"),
        ("ru_RU", "0", "EUR", false, "0,00 евро", "0,00\u{00A0}€"),
        ("ru_RU", "0", "EUR", true, "0,00 евро", "0,00\u{00A0}€"),
        ("ru_RU", "-12.34", "USD", true, "−12,34 доллара США", "−12,34\u{00A0}$"),
        ("ru_RU", "12.34", "EUR", true, "+12,34 евро", "+12,34\u{00A0}€"),
        ("en_US", "123", "JPY", false, "123 Japanese yen", "¥123"),
        ("ru_RU", "123", "JPY", false, "123 японские иены", "123\u{00A0}¥"),
    ])
    func exactValueHasFullCurrencyName(
        locale: String, amount: String, currency: String, signed: Bool, spoken: String, visible: String
    ) throws {
        let localizer = Localizer(locale: Locale(identifier: locale))
        let money = try Money(amount, currency: Currency(code: currency))
        #expect(localizer.spokenMoney(money, signed: signed) == spoken)
        #expect(localizer.money(money, signed: signed) == visible)
    }

    @Test(arguments: [
        ("12.34", "+12.34 Bosnia-Herzegovina convertible marks"),
        ("-12.34", "−12.34 Bosnia-Herzegovina convertible marks"),
    ])
    func currencyNameRetainsItsHyphen(amount: String, spoken: String) throws {
        let localizer = Localizer(locale: Locale(identifier: "en_US"))
        let money = try Money(amount, currency: Currency(code: "BAM"))
        #expect(localizer.spokenMoney(money, signed: true) == spoken)
    }
}
