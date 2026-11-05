import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeEntryRateTests {
    @Test(arguments: ["en_US", "ru_RU"])
    func exactRatesKeepMoreThanCurrencyPrecision(locale: String) throws {
        let input = locale == "ru_RU" ? "2,123456789" : "2.123456789"
        #expect(try NativeEntryRateInput.parse(input, locale: .init(identifier: locale)) == ExactDecimal("2.123456789"))
    }
    @Test(arguments: ["0", "-1", "1,234.5", "1e2", "1.", ".5"])
    func invalidRateKeepsInput(input: String) {
        #expect(throws: (any Error).self) { try NativeEntryRateInput.parse(input, locale: .init(identifier: "en_US")) }
    }
}
