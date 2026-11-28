import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Purchase settings amounts")
struct NativePurchaseAmountInputTests {
    private let english = Locale(identifier: "en_US")
    private let russian = Locale(identifier: "ru_RU")

    #if os(iOS)
        @Test("A positive rate below one minute per yen keeps its fractional minutes")
        @MainActor func subminuteRate() throws {
            let rate = try MoneyTimeRate(
                perHour: ExactRational(ExactDecimal(integer: 1200)), currency: Currency(code: "JPY"))
            #expect(NativeLifeTimeRatePage.minutesPerUnit(rate, locale: russian) == "0,05")
        }

        @Test("The converter accepts fractional minutes in a currency with no minor units")
        @MainActor func fractionalMinutes() throws {
            let yen = try Currency(code: "JPY")
            let rate = try MoneyTimeRate(perHour: ExactRational(ExactDecimal(integer: 1200)), currency: yen)
            #expect(
                NativeLifeTimeRatePage.money(forMinutes: "90,5", at: rate, locale: russian)
                    == Money(ExactDecimal(integer: 1810), currency: yen))
            #expect(NativeLifeTimeRatePage.money(forMinutes: "-0,5", at: rate, locale: russian) == nil)
        }
    #endif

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
        #expect(NativePurchaseAmountInput.setting("12.5", currency: euro, locale: russian) == .invalid)
        let stored = try Money("12.50", currency: euro)
        #expect(NativePurchaseAmountInput.setting("12.50", currency: euro, locale: english) == .value(stored))
        let filled = LocalizedMoneyInput.text(stored, locale: russian)
        #expect(NativePurchaseAmountInput.setting(filled, currency: euro, locale: russian) == .value(stored))
    }
}
