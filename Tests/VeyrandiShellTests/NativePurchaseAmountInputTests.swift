import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Purchase settings amounts")
struct NativePurchaseAmountInputTests {
    private let english = Locale(identifier: "en_US")
    private let russian = Locale(identifier: "ru_RU")

    @Test("The review minimum is an amount of the reporting currency")
    func reviewMinimumNamesTheReportingCurrency() throws {
        let euro = try Currency(code: "EUR")
        let yen = try Currency(code: "JPY")
        #expect(NativePurchaseAmountInput.reviewMinimum(reportingCurrency: euro, locale: english) == "€50.00")
        #expect(
            NativePurchaseAmountInput.reviewMinimum(reportingCurrency: euro, locale: russian) == "50,00\u{00A0}€")
        #expect(NativePurchaseAmountInput.reviewMinimum(reportingCurrency: yen, locale: english) == "¥50")
        #expect(NativePurchaseAmountInput.reviewMinimum(reportingCurrency: nil, locale: english) == "50")
    }

    @Test("Text that is not an amount does not clear a stored setting")
    func invalidTextIsNotAClear() throws {
        let euro = try Currency(code: "EUR")
        #expect(NativePurchaseAmountInput.setting("", currency: euro, locale: english) == .clear)
        #expect(NativePurchaseAmountInput.setting("  ", currency: euro, locale: english) == .clear)
        #expect(NativePurchaseAmountInput.setting("0", currency: euro, locale: english) == .clear)
        #expect(NativePurchaseAmountInput.setting("12.5.0", currency: euro, locale: english) == .invalid)
        #expect(NativePurchaseAmountInput.setting("-3", currency: euro, locale: english) == .invalid)
        #expect(NativePurchaseAmountInput.setting("12.50", currency: nil, locale: english) == .invalid)
        // The canonical text of a stored amount is not Russian input: the field must be filled in the locale.
        #expect(NativePurchaseAmountInput.setting("12.5", currency: euro, locale: russian) == .invalid)
        let stored = try Money("12.50", currency: euro)
        #expect(NativePurchaseAmountInput.setting("12.50", currency: euro, locale: english) == .value(stored))
        let filled = LocalizedMoneyInput.text(stored, locale: russian)
        #expect(NativePurchaseAmountInput.setting(filled, currency: euro, locale: russian) == .value(stored))
    }
}
