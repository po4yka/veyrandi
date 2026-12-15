import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension NativeEntrySession {

    private func unit(_ reference: ScopedReference<AccountUnit>?) -> AccountUnit? {
        book?.units.first { $0.id == reference?.id && $0.metadata.spaceID == reference?.spaceID }
    }

    public var parsedInputAmount: Money? {
        guard let amount = inputValue, amount.isPositive else { return nil }
        return amount
    }
    public var inputValue: Money? {
        guard let draft = draft, let source = unit(draft.source) else { return nil }
        let currency = draft.foreignCurrency ?? source.currency
        let inputLocale = Locale(identifier: draft.inputLocaleIdentifier)
        var amount = LocalizedMoneyInput.money(draft.amountText, currency: currency, locale: inputLocale)
        if amount == nil, defaults?.arithmetic == true,
            let value = NativeEntryArithmetic.evaluateIfAvailable(
                draft.amountText, maximumFractionDigits: currency.minorUnits,
                localeIdentifier: inputLocale.identifier)
        {
            let sum = Money(value, currency: currency)
            if sum.hasEntryPrecision { amount = sum }
        }
        return amount
    }
    public func parsedAmounts(rates: [ExchangeRateBasis] = []) -> NativeEntryAmounts? {
        guard let draft = draft, let source = unit(draft.source), let amount = parsedInputAmount else {
            return nil
        }
        let inputLocale = Locale(identifier: draft.inputLocaleIdentifier)
        do {
            guard draft.kind == .transfer else {
                guard amount.currency != source.currency else { return .init(amount: amount) }
                return .init(
                    amount: amount,
                    rate: try NativeEntryRate.basis(
                        for: draft, source: amount.currency, destination: source.currency, rates: rates,
                        locale: inputLocale))
            }
            guard let destination = unit(draft.destination) else { return nil }
            let crossCurrency = source.currency != destination.currency
            let received =
                crossCurrency
                ? try LocalizedMoneyInput.parse(
                    draft.receivedText, currency: destination.currency, locale: inputLocale)
                : nil
            let fee =
                draft.feeText.isEmpty
                ? nil : try LocalizedMoneyInput.parse(draft.feeText, currency: source.currency, locale: inputLocale)
            let rate =
                crossCurrency
                ? try NativeEntryRate.basis(
                    for: draft, source: source.currency, destination: destination.currency, rates: [],
                    locale: inputLocale) : nil
            return .init(amount: amount, received: received, fee: fee, rate: rate)
        } catch { return nil }
    }
}
