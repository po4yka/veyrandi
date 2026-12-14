public import Foundation
public import VeyrandiCore

extension NativeRuleSuggestion {
    public static func resolveIfAvailable(_ draft: NativeEntryDraft, in book: LedgerBook) -> NativeRuleSuggestion? {
        do { return try resolve(draft, in: book) } catch { return nil }
    }

    public static func effectiveRulesIfAvailable(_ draft: NativeEntryDraft, in book: LedgerBook)
        -> [ClassificationRule]
    {
        do { return try effectiveRules(draft, in: book) } catch { return [] }
    }

    public static func applyingIfAvailable(to draft: NativeEntryDraft, in book: LedgerBook) -> NativeEntryDraft? {
        do { return try applying(to: draft, in: book) } catch { return nil }
    }
}

extension NativeEntryRate {
    public static func basisIfAvailable(
        for draft: NativeEntryDraft, source: Currency, destination: Currency, rates: [ExchangeRateBasis],
        locale: Locale
    ) -> ExchangeRateBasis? {
        do {
            return try basis(for: draft, source: source, destination: destination, rates: rates, locale: locale)
        } catch { return nil }
    }

    public static func savedRateIfAvailable(
        pair: CurrencyPair, on date: FinancialDate, rates: [ExchangeRateBasis]
    ) -> ExchangeRateBasis? {
        do { return try savedRate(pair: pair, on: date, rates: rates) } catch { return nil }
    }
}

extension NativeEntryArithmetic {
    public static func evaluateIfAvailable(
        _ text: String, maximumFractionDigits: Int, localeIdentifier: String
    ) -> ExactDecimal? {
        do {
            return try evaluate(text, maximumFractionDigits: maximumFractionDigits, localeIdentifier: localeIdentifier)
        } catch { return nil }
    }
}

extension NativeTemplateSeed {
    public static func templateIfAvailable(
        from draft: NativeEntryDraft, amount: Money?, in book: LedgerBook, at instant: Date
    ) -> EntryTemplate? {
        do { return try template(from: draft, amount: amount, in: book, at: instant) } catch { return nil }
    }

    public static func templateIfAvailable(
        from event: LedgerEvent, in book: LedgerBook, at instant: Date
    ) -> EntryTemplate? {
        do { return try template(from: event, in: book, at: instant) } catch { return nil }
    }
}

extension NativeEntryDraft {
    public func selectingCurrencyIfAvailable(_ currency: Currency, in book: LedgerBook) -> NativeEntryDraft? {
        do { return try selectingCurrency(currency, in: book) } catch { return nil }
    }
}

extension NativeAccountSetup {
    public func commandIfAvailable(
        _ terms: NativeAccountTerms, spaceID: SpaceID, deviceID: UUID, instant: Date
    ) -> LedgerCommand? {
        do { return try command(terms, spaceID: spaceID, deviceID: deviceID, instant: instant) } catch { return nil }
    }
}

extension MoneyCalculations {
    public static func convertedMoneyIfAvailable(_ money: Money, using rate: ExchangeRateBasis) -> Money? {
        do { return try converted(money, using: rate).money } catch { return nil }
    }
}
