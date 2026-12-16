public import Foundation
public import VeyrandiCore

public enum NativeEntryRate {
    private static let derivedScale = 12
    private static let maximumScale = 30

    public static func basis(
        for draft: NativeEntryDraft, source: Currency, destination: Currency, rates: [ExchangeRateBasis],
        locale: Locale
    ) throws -> ExchangeRateBasis {
        let pair = CurrencyPair(source: source, destination: destination)
        let saved = try savedRate(pair: pair, on: draft.date, rates: rates)
        guard !draft.rateText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            guard let saved else { throw DomainValidationError.missingReference("accepted conversion basis") }
            return saved
        }
        let value = try NativeEntryRateInput.parse(draft.rateText, locale: locale)
        let captured = (draft.original ?? draft.repeatedEvent)?.content.conversionRates ?? []
        let retained = captured + [saved].compactMap { $0 }
        let match = retained.first { $0.pair == pair && $0.rate == value && $0.provenance.date <= draft.date }
        if let match { return match }
        return try .init(
            pair: pair, rate: value, provenance: .init(source: "Manual entry", date: draft.date, manualOverride: true))
    }

    public static func transferBasis(
        for draft: NativeEntryDraft, sent: Money, received: Money, locale: Locale
    ) throws -> ExchangeRateBasis {
        guard draft.rateText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return try basis(
                for: draft, source: sent.currency, destination: received.currency, rates: [], locale: locale)
        }
        guard let rate = try derived(from: sent, to: received, on: draft.date, source: "Transfer amounts") else {
            throw DomainValidationError.invalidValue("transfer amounts")
        }
        return rate
    }

    static func derived(
        from amount: Money, to result: Money, on date: FinancialDate, source: String
    ) throws -> ExchangeRateBasis? {
        try amount.requirePositive()
        try result.requirePositive()
        let exact = try ExactRational(result.amount).divided(by: ExactRational(amount.amount))
        for scale in derivedScale...maximumScale {
            let value = try exact.quantized(using: DecimalQuantization(scale: scale)).value
            guard value.isPositive else { continue }
            let rate = try ExchangeRateBasis(
                pair: .init(source: amount.currency, destination: result.currency), rate: value,
                provenance: .init(source: source, date: date, manualOverride: true))
            if try MoneyCalculations.converted(amount, using: rate).money == result { return rate }
        }
        return nil
    }

    public static func shortRate(
        _ rate: ExactDecimal, sent: Money, received: Money
    ) -> (rate: ExactDecimal, exact: Bool) {
        do {
            let value = ExactRational(rate)
            let short = try value.quantized(using: .init(scale: 6))
            let product = try value.multiplied(by: ExactRational(sent.amount))
            let exact = try product.compared(to: ExactRational(received.amount)) == .orderedSame
            guard short.value.isPositive else { return (rate, exact) }
            return (short.value, exact && !short.wasRounded)
        } catch { return (rate, false) }
    }

    public static func savedRate(
        pair: CurrencyPair, on date: FinancialDate, rates: [ExchangeRateBasis]
    ) throws -> ExchangeRateBasis? {
        let one = try Money("1", currency: pair.source)
        guard let found = try NativeCurrencyConverter.convert(one, to: pair.destination, rates: rates, today: date)
        else { return nil }
        if case .direct(let basis) = found.route { return basis }
        let rate = try found.rate.quantized(using: .init(scale: derivedScale)).value
        guard rate > .zero else { return nil }
        return try .init(
            pair: pair, rate: rate,
            provenance: .init(
                source: found.sources.joined(separator: ", "), date: found.rateDate ?? date,
                manualOverride: found.isManual))
    }
}

extension NativeEntryDraft {
    public mutating func dropCapturedRate(changedFrom previous: Self) {
        guard kind == .transfer, rateText == previous.rateText,
            amountText != previous.amountText || receivedText != previous.receivedText,
            let value = NativeEntryRateInput.value(rateText, locale: Locale(identifier: inputLocaleIdentifier)),
            (original ?? repeatedEvent)?.content.conversionRates.contains(where: { $0.rate == value }) == true
        else { return }
        rateText = ""
    }
}
