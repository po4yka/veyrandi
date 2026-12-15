import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Purchase settings amounts")
struct NativePurchaseAmountInputTests {
    private let english = Locale(identifier: "en_US")
    private let russian = Locale(identifier: "ru_RU")

    @Test func reopeningAScenarioPreservesItsFloorWhenReportingChanges() throws {
        var scenario = NativePlanScenario(name: "Move", floor: try Money("22", currency: .usd))
        let reopened = NativePlanFloorInput(scenario.floor, locale: english)
        #expect(reopened.currency(reporting: .eur) == .usd)
        scenario.floor = try #require(reopened.value(reporting: .eur, locale: english))
        #expect(try scenario.floor == Money("22", currency: .usd))
        var edited = NativePlanFloorInput(scenario.floor, locale: russian)
        edited.text = "22,50"
        #expect(try edited.value(reporting: .eur, locale: russian) == Money("22.50", currency: .usd))
        edited.text = "22,"
        #expect(edited.value(reporting: .eur, locale: russian) == nil)
        let new = NativePlanFloorInput(nil, locale: english)
        #expect(new.value(reporting: .eur, locale: english) == Money(.zero, currency: .eur))
    }

    @Test("Switching currencies keeps separate raw drafts, including incomplete amounts")
    func currencyDraft() throws {
        let eur = try Currency(code: "EUR")
        let gel = try Currency(code: "GEL")
        var amounts = NativeCurrencyDraft<String>()
        #expect(amounts.change(from: nil, to: eur, current: "8,", empty: "") == "8,")
        #expect(amounts.change(from: eur, to: eur, current: "8,50", empty: "") == "8,50")
        #expect(amounts.change(from: eur, to: gel, current: "8,50", empty: "").isEmpty)
        #expect(amounts.change(from: gel, to: eur, current: "24", empty: "") == "8,50")
        #expect(amounts.change(from: eur, to: gel, current: "", empty: "") == "24")
    }

    @Test func freshUnassignedInputWinsOverCachedAmounts() throws {
        let eur = try Currency(code: "EUR")
        var amounts = NativeCurrencyDraft<String>()
        #expect(amounts.change(from: eur, to: nil, current: "50", empty: "").isEmpty)
        #expect(amounts.change(from: nil, to: eur, current: "", empty: "") == "50")
        #expect(amounts.change(from: eur, to: nil, current: "50", empty: "").isEmpty)
        #expect(amounts.change(from: nil, to: eur, current: "80,", empty: "") == "80,")
        var parts = NativeCurrencyDraft<(String, String, String)>()
        let empty = ("", "", "")
        _ = parts.change(from: eur, to: nil, current: ("50", "1", "2"), empty: empty)
        let next = parts.change(from: nil, to: eur, current: ("", "0", ""), empty: empty)
        #expect(next.0.isEmpty && next.1 == "0" && next.2.isEmpty)
    }

    @Test("A returning purchase draft retains its charges without revealing them on focus")
    func hiddenPurchaseDraft() throws {
        let euro = try Currency(code: "EUR")
        let lari = try Currency(code: "GEL")
        let empty = ("", "", "")
        var fields = NativeCurrencyDraft<(String, String, String)>()
        let other = fields.change(from: euro, to: lari, current: ("8,50", "1", "0"), empty: empty)
        #expect(other.0.isEmpty && other.1.isEmpty && other.2.isEmpty)
        var display = NativeRetainedNameInput()
        let typed = display.replace("1", hidden: true, focused: true)
        let replacement = try #require(typed)
        let restored = fields.change(from: lari, to: euro, current: ("24", replacement, ""), empty: empty)
        display.reset()
        #expect(restored.0 == "8,50" && restored.1 == "1" && restored.2 == "0")
        #expect(display.text(restored.1, hidden: true, focused: true).isEmpty)
        #expect(display.replace("", hidden: true, focused: true) == nil)
        #expect(display.text(restored.1, hidden: false, focused: true) == "1")
    }

    #if os(iOS)
        @Test("Installment fees need an explicit valid amount, including zero")
        @MainActor func installmentCharges() throws {
            let euro = try Currency(code: "EUR")
            var fields = NativePartsFields()
            fields.interest = "0"
            #expect(fields.terms(currency: euro, locale: russian, now: .now) == nil)
            fields.fees = "1,234"
            #expect(fields.terms(currency: euro, locale: russian, now: .now) == nil)
            fields.fees = "0"
            #expect(fields.terms(currency: euro, locale: russian, now: .now)?.fees?.isZero == true)
        }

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
