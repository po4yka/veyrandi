import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiUI

struct NativeInvestmentUnitPriceTests {
    @Test(arguments: [("en_US", "0.00001"), ("ru_RU", "0,00001")])
    func exactSubCentPriceUsesLocaleWithoutCashRounding(locale: String, digits: String) throws {
        let local = Localizer(locale: .init(identifier: locale))
        let money = try Money("0.00001", currency: .eur)
        #expect(local.unitPrice(money).contains(digits))
        #expect(local.unitPrice(money).contains("€"))
        #expect(!local.money(money).contains(digits))
    }
    @Test func maximumSupportedDecimalShapeKeepsItsLastDigit() throws {
        let local = Localizer(locale: .init(identifier: "en_US"))
        let decimal = "0." + String(repeating: "0", count: 127) + "1"
        let price = try Money(decimal, currency: .eur)
        #expect(local.unitPrice(price).contains(decimal))
        let significant = "1." + String(repeating: "1", count: 37)
        #expect(local.unitPrice(try Money(significant, currency: .eur)).contains(significant))
    }
    @Test func zeroNegativeAndCurrencyStaySeparateFromTheLocale() throws {
        let local = Localizer(locale: .init(identifier: "en_US"))
        #expect(local.unitPrice(try Money("0", currency: .eur)) == "€0.00")
        #expect(local.unitPrice(try Money("-0.00001", currency: .eur)) == "−€0.00001")
        let jpy = try Currency(code: "JPY")
        #expect(local.unitPrice(try Money("1.234", currency: jpy)).contains("1.234"))
        #expect(local.unitPrice(try Money("1.234", currency: jpy)).contains("¥"))
        #expect(local.money(try Money("1", currency: .eur)) == "€1.00")
    }
}
