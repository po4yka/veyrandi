public import Foundation
public import VeyrandiCore

public enum NativeEntryRate {
    private static let derivedScale = 12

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
