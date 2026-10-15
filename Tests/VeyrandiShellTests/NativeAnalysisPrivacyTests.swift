import Foundation
import Testing
import VeyrandiUI

struct NativeAnalysisPrivacyTests {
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
