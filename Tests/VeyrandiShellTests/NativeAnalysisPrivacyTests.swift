import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

struct NativeAnalysisPrivacyTests {
    @Test func convertedAmountsAreMarkedAndSpokenOnlyWhenVisible() throws {
        let amount = try Money("8983.22", currency: .eur)
        for (language, spoken, hidden) in [
            ("en_US", "About 8,983.22 euros", "Amounts are hidden"),
            ("ru_RU", "Примерно 8\u{A0}983,22 евро", "Суммы скрыты"),
        ] {
            let locale = Locale(identifier: language)
            let exact = NativeAnalysisMoneyText(amount, estimated: false, hidden: false, locale: locale)
            let estimate = NativeAnalysisMoneyText(amount, estimated: true, hidden: false, locale: locale)
            #expect(!exact.shown.contains("≈"))
            #expect(estimate.shown == "≈\u{A0}" + exact.shown)
            #expect(estimate.spoken == spoken)
            let masked = NativeAnalysisMoneyText(amount, estimated: true, hidden: true, locale: locale)
            #expect(masked.shown == hidden)
            #expect(masked.spoken == hidden)
        }
    }

    @Test(arguments: ["500 expense", "−1000 less", "Доход 3000 ₽"])
    func hiddenAccountIdentityCannotDiscloseFinancialText(name: String) {
        #expect(
            NativeAnalysisAccountPresentation.name(name, hidden: true, locale: Locale(identifier: "en_US")) == "Account"
        )
        #expect(
            NativeAnalysisAccountPresentation.name(name, hidden: true, locale: Locale(identifier: "ru_RU")) == "Счёт")
        #expect(
            NativeAnalysisAccountPresentation.name(name, hidden: false, locale: Locale(identifier: "en_US")) == name)
    }
}
