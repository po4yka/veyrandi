import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryRateTests {
    @Test(arguments: ["en_US", "ru_RU"])
    func exactRatesKeepMoreThanCurrencyPrecision(locale: String) throws {
        let input = locale == "ru_RU" ? "2,123456789" : "2.123456789"
        #expect(try NativeEntryRateInput.parse(input, locale: .init(identifier: locale)) == ExactDecimal("2.123456789"))
    }
    @Test(arguments: [
        ("3", "100", "300", "3", true), ("3.079142857143", "35", "107.77", "3.079143", false),
        ("0.5", "2000000000000.01", "1000000000000", "0.5", false),
        ("0.000000000033", "1000000000000", "33", "0.000000000033", true),
    ])
    func theShownRateIsExactOnlyWhenTheAmountsAgree(
        rate: String, sent: String, received: String, text: String, exact: Bool
    ) throws {
        let shown = try NativeEntryRate.shortRate(
            ExactDecimal(rate), sent: Money(sent, currency: .usd), received: Money(received, currency: .eur))
        #expect(shown.rate.canonicalString == text && shown.exact == exact)
    }
    @Test(arguments: ["0", "-1", "1,234.5", "1e2", "1.", ".5"])
    func invalidRateKeepsInput(input: String) {
        #expect(throws: (any Error).self) { try NativeEntryRateInput.parse(input, locale: .init(identifier: "en_US")) }
    }
}
