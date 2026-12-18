import Foundation
import Testing
import VeyrandiCore
import VeyrandiUI

struct NativeEntryAccountPresentationTests {
    @Test("Hidden default account labels keep words and hide digits in both supported languages")
    func hidesSavedFinancialNames() throws {
        let currency = try Currency(code: "EUR")
        let name = "Salary €900 more income"
        #expect(
            NativeEntryAccountPresentation.label(
                name: name, currency: currency, hidden: true, locale: .init(identifier: "en_US"))
                == "Salary •••• more income · EUR")
        #expect(
            NativeEntryAccountPresentation.label(
                name: name, currency: currency, hidden: true, locale: .init(identifier: "ru_RU"))
                == "Salary •••• more income · EUR")
        #expect(
            NativeEntryAccountPresentation.label(
                name: name, currency: currency, hidden: false, locale: .init(identifier: "en_US"))
                == "Salary €900 more income · EUR")
    }
}
