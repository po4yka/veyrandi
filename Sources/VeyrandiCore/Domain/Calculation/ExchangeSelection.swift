public struct ExchangeSelectionPolicy: Hashable, Sendable {
    public let maximumAgeDays: Int?
    public let preferredSource: String?
    public let preferManual: Bool

    public init(maximumAgeDays: Int? = nil, preferredSource: String? = nil, preferManual: Bool = true) throws {
        guard maximumAgeDays.map({ $0 >= 0 }) ?? true else {
            throw DomainValidationError.outOfRange("exchange freshness")
        }
        if let preferredSource { try PlanningValidation.name(preferredSource) }
        self.maximumAgeDays = maximumAgeDays
        self.preferredSource = preferredSource
        self.preferManual = preferManual
    }
}

public struct SelectedExchangeRate: Hashable, Sendable {
    public let observation: ExchangeRateBasis
    public let inverted: Bool
    public let multiplier: ExactRational
}

public enum ExchangeSelection {
    public static func select(
        pair: CurrencyPair, asOf: FinancialDate, rates: [ExchangeRateBasis],
        policy: ExchangeSelectionPolicy? = nil
    ) throws -> SelectedExchangeRate? {
        try PlanningValidation.unique(rates.map(\.id))
        let selectedPolicy = try policy ?? ExchangeSelectionPolicy()
        let eligible = rates.filter { rate in
            let matches =
                rate.pair == pair
                || (rate.pair.source == pair.destination && rate.pair.destination == pair.source)
            return matches && rate.provenance.date <= asOf
                && (selectedPolicy.preferredSource.map { sourceMatches(source: rate.provenance.source, preferred: $0) }
                    ?? true)
                && (selectedPolicy.maximumAgeDays.map { rate.provenance.date.days(to: asOf) <= $0 } ?? true)
        }
        let ordered = eligible.sorted {
            if selectedPolicy.preferManual, $0.provenance.manualOverride != $1.provenance.manualOverride {
                return $0.provenance.manualOverride
            }
            if $0.provenance.date != $1.provenance.date { return $0.provenance.date > $1.provenance.date }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        guard let first = ordered.first else { return nil }
        let result = try resolved(first, pair: pair)
        for rate in ordered.dropFirst() where rate.provenance.date == first.provenance.date {
            if selectedPolicy.preferManual, rate.provenance.manualOverride != first.provenance.manualOverride {
                continue
            }
            guard try resolved(rate, pair: pair).multiplier == result.multiplier else {
                throw DomainValidationError.conflict
            }
        }
        return result
    }

    /// A preferred source without `:` names the source part of a provenance such as `nbg:officialReference/NBG`;
    /// a preferred source with `:` must equal the whole provenance source.
    private static func sourceMatches(source: String, preferred: String) -> Bool {
        source == preferred || (!preferred.contains(":") && source.prefix(while: { $0 != ":" }) == preferred)
    }

    private static func resolved(_ rate: ExchangeRateBasis, pair: CurrencyPair) throws -> SelectedExchangeRate {
        let inverted = rate.pair != pair
        let value = ExactRational(rate.rate)
        return try SelectedExchangeRate(
            observation: rate, inverted: inverted, multiplier: inverted ? ExactRational.one.divided(by: value) : value)
    }
}
