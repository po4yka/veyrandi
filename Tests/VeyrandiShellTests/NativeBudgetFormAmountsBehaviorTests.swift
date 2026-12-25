import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Budget form amounts")
struct NativeBudgetFormAmountsBehaviorTests {
    private func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    private func input(envelopes: Int = 0) throws -> NativeBudgetInput {
        var value = NativeBudgetInput(
            spaceID: SpaceID(), anchor: try FinancialDate(year: 2026, month: 9, day: 1),
            horizonEnd: try FinancialDate(year: 2026, month: 12, day: 31))
        value.name = "Household"; value.currency = .eur
        value.envelopes = (0..<envelopes).map { _ in .init(categoryID: .init()) }
        return value
    }

    @Test("One limit saves its exact amount; the cap counts only with a rollover")
    func singleLimitAndCap() throws {
        var value = try input()
        let texts = NativeBudgetFormAmounts.Texts(limit: "250.75", cap: "100", envelopes: [:])
        let plain = try #require(NativeBudgetFormAmounts.save(value, texts: texts, locale: englishLocale))
        #expect(plain.limit == (try eur("250.75")))
        #expect(plain.cap == nil && plain.envelopes.isEmpty)
        value.rollover = .positiveOnly
        let capped = try #require(NativeBudgetFormAmounts.save(value, texts: texts, locale: englishLocale))
        #expect(capped.cap == (try eur("100")))
        let zeroCap = NativeBudgetFormAmounts.Texts(limit: "250.75", cap: "0", envelopes: [:])
        #expect(NativeBudgetFormAmounts.save(value, texts: zeroCap, locale: englishLocale) == nil)
        let uncapped = NativeBudgetFormAmounts.Texts(limit: "250.75", cap: "", envelopes: [:])
        #expect(NativeBudgetFormAmounts.save(value, texts: uncapped, locale: englishLocale)?.cap == nil)
        let russian = NativeBudgetFormAmounts.Texts(limit: "1234,50", cap: "", envelopes: [:])
        #expect(
            NativeBudgetFormAmounts.save(value, texts: russian, locale: russianLocale)?.limit == (try eur("1234.50")))
    }

    @Test(
        "A text that is not an amount, a missing name, or a reversed horizon saves nothing",
        arguments: [
            ("abc", "", "Household", false), ("", "", "Household", false), ("40", "x", "Household", false),
            ("40", "", "  ", false), ("40", "", "Household", true),
        ]
    )
    func refusedSaves(limit: String, cap: String, name: String, reversed: Bool) throws {
        var value = try input()
        value.rollover = .signed
        value.name = name
        if reversed { value.horizonEnd = try FinancialDate(year: 2026, month: 8, day: 31) }
        let texts = NativeBudgetFormAmounts.Texts(limit: limit, cap: cap, envelopes: [:])
        #expect(NativeBudgetFormAmounts.save(value, texts: texts, locale: englishLocale) == nil)
    }

    @Test("Without a currency nothing saves, checks, or totals, and no envelope has a reason")
    func noCurrency() throws {
        var value = try input(envelopes: 1)
        value.currency = nil
        let texts = NativeBudgetFormAmounts.Texts(limit: "", cap: "", envelopes: [value.envelopes[0].ruleID: "abc"])
        #expect(NativeBudgetFormAmounts.save(value, texts: texts, locale: englishLocale) == nil)
        #expect(NativeBudgetFormAmounts.reasons(value, texts: texts, locale: englishLocale, minimums: [:]).isEmpty)
        #expect(NativeBudgetFormAmounts.check(value, texts: texts, locale: englishLocale) == nil)
        #expect(NativeBudgetFormAmounts.total(value, texts: texts, locale: englishLocale) == nil)
    }

    @Test("Envelopes save their exact sum as the budget limit")
    func envelopeSum() throws {
        let value = try input(envelopes: 2)
        let first = value.envelopes[0].ruleID, second = value.envelopes[1].ruleID
        let texts = NativeBudgetFormAmounts.Texts(limit: "999", cap: "", envelopes: [first: "120.50", second: "79.50"])
        let saved = try #require(NativeBudgetFormAmounts.save(value, texts: texts, locale: englishLocale))
        #expect(saved.limit == (try eur("200.00")))
        #expect(saved.envelopes == [first: try eur("120.50"), second: try eur("79.50")])
        #expect(NativeBudgetFormAmounts.total(value, texts: texts, locale: englishLocale) == (try eur("200.00")))
    }

    @Test("An envelope without any text gives no total")
    func envelopeWithoutText() throws {
        let value = try input(envelopes: 2)
        let first = value.envelopes[0].ruleID
        let texts = NativeBudgetFormAmounts.Texts(limit: "", cap: "", envelopes: [first: "10"])
        #expect(NativeBudgetFormAmounts.total(value, texts: texts, locale: englishLocale) == nil)
    }

    @Test("A minimum in another currency does not block the envelope")
    func otherCurrencyMinimum() throws {
        let value = try input(envelopes: 1)
        let rule = value.envelopes[0].ruleID
        let texts = NativeBudgetFormAmounts.Texts(limit: "", cap: "", envelopes: [rule: "5"])
        let minimums = [rule: try Money("50", currency: .usd)]
        #expect(NativeBudgetFormAmounts.reasons(value, texts: texts, locale: englishLocale, minimums: minimums).isEmpty)
        #expect(
            NativeBudgetFormAmounts.save(value, texts: texts, locale: englishLocale, minimums: minimums)?.limit
                == (try eur("5")))
    }

    @Test("The Check group counts a text that is not valid as no limit")
    func checkAmounts() throws {
        let single = try input()
        let invalid = NativeBudgetFormAmounts.Texts(limit: "12,a", cap: "", envelopes: [:])
        #expect(
            NativeBudgetFormAmounts.check(single, texts: invalid, locale: englishLocale) == .init(limit: try eur("0")))
        let valid = NativeBudgetFormAmounts.Texts(limit: "300", cap: "", envelopes: [:])
        #expect(NativeBudgetFormAmounts.check(single, texts: valid, locale: englishLocale)?.limit == (try eur("300")))
        let split = try input(envelopes: 3)
        let ids = split.envelopes.map(\.ruleID)
        let texts = NativeBudgetFormAmounts.Texts(
            limit: "", cap: "", envelopes: [ids[0]: "40", ids[1]: "-5", ids[2]: "x"])
        let checked = try #require(NativeBudgetFormAmounts.check(split, texts: texts, locale: englishLocale))
        #expect(checked.limit == (try eur("40")))
        #expect(checked.envelopes == [ids[0]: try eur("40")])
        #expect(NativeBudgetFormAmounts.total(split, texts: texts, locale: englishLocale) == nil)
        let reasons = NativeBudgetFormAmounts.reasons(split, texts: texts, locale: englishLocale, minimums: [:])
        #expect(reasons == [ids[1]: .notValid(text: "-5"), ids[2]: .notValid(text: "x")])
    }

    @Test("The reason texts name each category, hide amounts, and skip valid envelopes")
    func reasonTexts() throws {
        let value = try input(envelopes: 3)
        let ids = value.envelopes.map(\.ruleID)
        let metadata = try RecordMetadata(spaceID: value.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let groceries = try VeyrandiCore.Category(
            id: value.envelopes[0].categoryID, metadata: metadata, name: "Groceries", color: .housing)
        let cafe = try VeyrandiCore.Category(
            id: value.envelopes[1].categoryID, metadata: metadata, name: "Cafe",
            color: .housing)
        let texts = NativeBudgetFormAmounts.Texts(
            limit: "", cap: "", envelopes: [ids[0]: "10", ids[1]: "ab", ids[2]: ""])
        let minimums = [ids[0]: try eur("25")]
        let shown = NativeBudgetFormAmounts.reasonTexts(
            value, texts: texts, locale: englishLocale, minimums: minimums,
            shown: .init(categories: [groceries, cafe], locale: englishLocale, hidden: false))
        let below = "Groceries needs at least €25.00 for confirmed limit moves."
        #expect(shown.count == 3)
        #expect(shown[ids[0]] == .init(row: below, hint: below))
        #expect(shown[ids[1]] == .init(row: "Not valid: ab", hint: "Cafe: Amount is missing or not a number."))
        #expect(shown[ids[2]]?.row == "No limit")
        #expect(shown[ids[2]]?.hint.hasSuffix("Enter a limit above zero.") == true)
        #expect(shown[ids[2]]?.hint.contains("Groceries") == false)
        #expect(NativeBudgetFormAmounts.first(shown, in: value) == below)
        let hidden = NativeBudgetFormAmounts.reasonTexts(
            value, texts: texts, locale: englishLocale, minimums: minimums,
            shown: .init(categories: [groceries, cafe], locale: russianLocale, hidden: true))
        let hiddenBelow = try #require(hidden[ids[0]])
        #expect(!hiddenBelow.row.contains("25") && !hiddenBelow.hint.contains("25"))
        #expect(hiddenBelow.row.contains("••••"))
        let valid = NativeBudgetFormAmounts.Texts(
            limit: "", cap: "", envelopes: [ids[0]: "30", ids[1]: "1", ids[2]: "2"])
        let none = NativeBudgetFormAmounts.reasonTexts(
            value, texts: valid, locale: englishLocale, minimums: minimums,
            shown: .init(categories: [groceries, cafe], locale: englishLocale, hidden: false))
        #expect(none.isEmpty)
        let noHint = NativeBudgetFormAmounts.first(none, in: value)
        #expect(noHint == nil)
    }

    @Test("Hidden amounts show each digit of a category name as a dot in the reason and its hint")
    func hiddenReasonNames() throws {
        let value = try input(envelopes: 2)
        let ids = value.envelopes.map(\.ruleID)
        let metadata = try RecordMetadata(spaceID: value.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let rent = try VeyrandiCore.Category(
            id: value.envelopes[0].categoryID, metadata: metadata, name: "Rent 1200", color: .housing)
        let school = try VeyrandiCore.Category(
            id: value.envelopes[1].categoryID, metadata: metadata, name: "School 57", color: .housing)
        let texts = NativeBudgetFormAmounts.Texts(limit: "", cap: "", envelopes: [ids[0]: "10", ids[1]: ""])
        let hidden = NativeBudgetFormAmounts.reasonTexts(
            value, texts: texts, locale: englishLocale, minimums: [ids[0]: try eur("25")],
            shown: .init(categories: [rent, school], locale: englishLocale, hidden: true))
        let below = "Rent •••• needs at least •••• for confirmed limit moves."
        #expect(hidden[ids[0]] == .init(row: below, hint: below))
        #expect(hidden[ids[1]]?.hint.hasPrefix("School ••") == true)
    }
}
