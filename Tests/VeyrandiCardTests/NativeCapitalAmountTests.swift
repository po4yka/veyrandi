import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiUI

struct NativeCapitalAmountTests {
    @Test("Exact full capital basis preserves sub-cent original amounts")
    func originalBasisKeepsItsDeclaredCurrencyAndScale() throws {
        let localizer = Localizer(locale: Locale(identifier: "en_US"))
        let tiny = try Money("0.0001", currency: .eur)
        #expect(localizer.capitalAmount(tiny) == "€0.0001")
        #expect(localizer.capitalAmount(MoneyCalculations.quantity(tiny)) == "€0.0001")
        #expect(localizer.money(tiny) == "€0.00")
        #expect(localizer.capitalAmount(MoneyCalculations.quantity(try Money("100", currency: .eur))) == "€100.00")
        let russian = Localizer(locale: Locale(identifier: "ru_RU"))
        #expect(russian.capitalAmount(tiny).contains("0,0001"))
        #expect(russian.capitalAmount(try Money("900.000001", currency: Currency(code: "JPY"))).contains("900,000001"))
    }
    @Test("Non-terminating remaining cost retains its exact reduced fraction and ISO currency")
    func rationalBasisDoesNotRoundIntoAFalseCashAmount() throws {
        let fraction = try ExactRational(numerator: ExactDecimal("100"), denominator: ExactDecimal("3"))
        let basis = ExactQuantity(value: fraction, unit: .money(.eur))
        #expect(Localizer(locale: Locale(identifier: "en_US")).capitalAmount(basis) == "100/3 EUR")
        #expect(Localizer(locale: Locale(identifier: "ru_RU")).capitalAmount(basis) == "100/3 EUR")
        #expect(
            Localizer(locale: Locale(identifier: "en_US")).capitalAmount(ExactQuantity(value: .one, unit: .scalar))
                == nil)
    }
}
