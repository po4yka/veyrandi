import Foundation
import Testing
import VeyrandiCore
import VeyrandiUI

struct NativeInvestmentPriceOriginLabelTests {
    @Test(arguments: ["en_US", "ru_RU"])
    func hiddenProviderIdentityDoesNotExposeItsFinancialText(localeIdentifier: String) throws {
        let source = try basis(origin: .provider(identifier: "I owe €500 outgoing", vintage: "Gain 125 more"))
        let original = source
        let locale = Locale(identifier: localeIdentifier)
        let projected = NativeInvestmentPriceOriginLabel.text(source.origin, hidden: true, locale: locale)
        #expect(projected == (localeIdentifier == "ru_RU" ? "Цена поставщика" : "Provider price"))
        #expect(source == original)
    }

    @Test(arguments: ["en_US", "ru_RU"])
    func revealKeepsTheExactOriginalProviderIdentifier(localeIdentifier: String) throws {
        let identifier = "  Exact 500 EUR outgoing provider  "
        let source = try basis(origin: .provider(identifier: identifier, vintage: "Original vintage"))
        let original = source
        #expect(
            NativeInvestmentPriceOriginLabel.text(
                source.origin, hidden: false, locale: Locale(identifier: localeIdentifier)) == identifier)
        #expect(source == original)
    }

    @Test(arguments: ["en_US", "ru_RU"])
    func manualPriceKeepsItsLocalizedMeaningInBothModes(localeIdentifier: String) throws {
        let source = try basis(origin: .manual)
        let expected = localeIdentifier == "ru_RU" ? "Цена указана вручную" : "Manual price"
        for hidden in [false, true] {
            #expect(
                NativeInvestmentPriceOriginLabel.text(
                    source.origin, hidden: hidden, locale: Locale(identifier: localeIdentifier)) == expected)
        }
    }

    private func basis(origin: PriceOrigin) throws -> PriceBasis {
        try .init(
            unitPrice: Money("25", currency: .eur),
            financialDate: .init(year: 2026, month: 10, day: 15),
            observedAt: Date(timeIntervalSince1970: 100), origin: origin)
    }
}
