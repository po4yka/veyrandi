import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeBudgetFormAmounts {
    struct Texts: Hashable {
        var limit: String
        var cap: String
        var envelopes: [EntityID<BudgetRule>: String]
    }

    enum Reason: Hashable {
        case noLimit
        case notValid(text: String)
        case notPositive
        case belowMoves(minimum: Money)
    }

    static func save(
        _ input: NativeBudgetInput, texts: Texts, locale: Locale, minimums: [EntityID<BudgetRule>: Money] = [:]
    ) -> NativeBudgetAmounts? {
        guard let currency = input.currency, !input.name.trimmingCharacters(in: .whitespaces).isEmpty,
            input.horizonEnd >= input.anchor,
            reasons(input, texts: texts, locale: locale, minimums: minimums).isEmpty
        else { return nil }
        do {
            let cap =
                input.rollover == .none || texts.cap.isEmpty
                ? nil : try LocalizedMoneyInput.parse(texts.cap, currency: currency, locale: locale)
            if let cap, !cap.isPositive { return nil }
            guard !input.envelopes.isEmpty else {
                let limit = try LocalizedMoneyInput.parse(texts.limit, currency: currency, locale: locale)
                return .init(limit: limit, cap: cap)
            }
            let limits = envelopes(input, texts: texts, currency: currency, locale: locale)
            guard limits.count == input.envelopes.count else { return nil }
            return .init(limit: try sum(limits.values, currency: currency), cap: cap, envelopes: limits)
        } catch { return nil }
    }

    static func reasons(
        _ input: NativeBudgetInput, texts: Texts, locale: Locale, minimums: [EntityID<BudgetRule>: Money]
    ) -> [EntityID<BudgetRule>: Reason] {
        guard let currency = input.currency else { return [:] }
        let limits = envelopes(input, texts: texts, currency: currency, locale: locale)
        var result: [EntityID<BudgetRule>: Reason] = [:]
        for envelope in input.envelopes {
            let rule = envelope.ruleID, text = texts.envelopes[rule] ?? ""
            guard let limit = limits[rule] else {
                let trimmed = text.trimmingCharacters(in: .whitespaces)
                result[rule] = trimmed.isEmpty ? .noLimit : .notValid(text: trimmed)
                continue
            }
            if !limit.isPositive {
                result[rule] = .notPositive
            } else if let minimum = minimums[rule], minimum.currency == currency, limit.amount < minimum.amount {
                result[rule] = .belowMoves(minimum: minimum)
            }
        }
        return result
    }

    struct ReasonText: Hashable {
        let row: String
        let hint: String
    }

    static func reasonTexts(  // swiftlint:disable:this function_parameter_count
        _ input: NativeBudgetInput, texts: Texts, locale: Locale, minimums: [EntityID<BudgetRule>: Money],
        categories: [VeyrandiCore.Category], display: Locale, hidden: Bool
    ) -> [EntityID<BudgetRule>: ReasonText] {
        let reasons = self.reasons(input, texts: texts, locale: locale, minimums: minimums)
        let names = Dictionary(categories.map { ($0.id, $0.name) }) { first, _ in first }
        var result: [EntityID<BudgetRule>: ReasonText] = [:]
        for envelope in input.envelopes {
            guard let reason = reasons[envelope.ruleID] else { continue }
            let name = names[envelope.categoryID] ?? ""
            result[envelope.ruleID] = .init(
                row: text(reason, name: name, locale: display, hidden: hidden),
                hint: hint(reason, name: name, locale: display, hidden: hidden))
        }
        return result
    }

    static func first(_ reasons: [EntityID<BudgetRule>: ReasonText], in input: NativeBudgetInput) -> String? {
        input.envelopes.lazy.compactMap { reasons[$0.ruleID]?.hint }.first
    }

    static func text(_ reason: Reason, name: String, locale: Locale, hidden: Bool) -> String {
        let localizer = Localizer(locale: locale)
        switch reason {
        case .noLimit:
            return localizer("No limit")
        case .notValid(let text):
            return localizer("Not valid: \(hidden ? NativeBudgetWarningText.hiddenAmount : text)")
        case .notPositive:
            return localizer("Enter a limit above zero.")
        case .belowMoves(let minimum):
            let amount = hidden ? NativeBudgetWarningText.hiddenAmount : localizer.money(minimum)
            return localizer("\(name) needs at least \(amount) for confirmed limit moves.")
        }
    }

    static func hint(_ reason: Reason, name: String, locale: Locale, hidden: Bool) -> String {
        let localizer = Localizer(locale: locale)
        let why: String
        switch reason {
        case .noLimit, .notPositive: why = localizer("Enter a limit above zero.")
        case .notValid: why = localizer("Amount is missing or not a number.")
        case .belowMoves: return text(reason, name: name, locale: locale, hidden: hidden)
        }
        return name + ": " + why
    }

    static func check(_ input: NativeBudgetInput, texts: Texts, locale: Locale) -> NativeBudgetAmounts? {
        guard let currency = input.currency else { return nil }
        let limits = envelopes(input, texts: texts, currency: currency, locale: locale)
        let limit =
            input.envelopes.isEmpty
            ? (LocalizedMoneyInput.money(texts.limit, currency: currency, locale: locale))
            : recordedSum(limits.values, currency: currency)
        return .init(limit: limit ?? Money(.zero, currency: currency), envelopes: limits)
    }

    static func total(_ input: NativeBudgetInput, texts: Texts, locale: Locale) -> Money? {
        guard let currency = input.currency else { return nil }
        let limits = envelopes(input, texts: texts, currency: currency, locale: locale)
        guard limits.count == input.envelopes.count else { return nil }
        return recordedSum(limits.values, currency: currency)
    }

    private static func recordedSum(_ values: some Sequence<Money>, currency: Currency) -> Money? {
        do {
            return try sum(values, currency: currency)
        } catch {
            NativeFailureLog.record("budget form amounts sum", error)
            return nil
        }
    }

    private static func envelopes(
        _ input: NativeBudgetInput, texts: Texts, currency: Currency, locale: Locale
    ) -> [EntityID<BudgetRule>: Money] {
        var result: [EntityID<BudgetRule>: Money] = [:]
        for envelope in input.envelopes {
            guard let text = texts.envelopes[envelope.ruleID],
                let money = LocalizedMoneyInput.money(text, currency: currency, locale: locale),
                !money.isNegative
            else { continue }
            result[envelope.ruleID] = money
        }
        return result
    }

    private static func sum(_ values: some Sequence<Money>, currency: Currency) throws -> Money {
        try values.reduce(Money(.zero, currency: currency)) { try $0.adding($1) }
    }
}
