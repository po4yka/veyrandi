import Foundation

public struct ExchangeSelectionPolicy: Hashable, Sendable {
    public let maximumAgeDays: Int?
    public let allowedSource: String?
    public let preferManual: Bool

    public init(maximumAgeDays: Int? = nil, allowedSource: String? = nil, preferManual: Bool = true) throws {
        guard maximumAgeDays.map({ $0 >= 0 }) ?? true else {
            throw DomainValidationError.outOfRange("exchange freshness")
        }
        if let allowedSource { try PlanningValidation.name(allowedSource) }
        self.maximumAgeDays = maximumAgeDays
        self.allowedSource = allowedSource
        self.preferManual = preferManual
    }
}

public struct SelectedExchangeRate: Hashable, Sendable {
    public let observation: ExchangeRateBasis
    public let inverted: Bool
    public let multiplier: ExactRational
}

/// Rates grouped by currency pair, in either orientation, so one selection scans only its own pair.
/// The index is derived from the rates, so it never takes part in equality or hashing.
struct ExchangeRateIndex: Hashable, Sendable {
    private struct Key: Hashable, Sendable {
        let low: String
        let high: String

        init(_ pair: CurrencyPair) {
            let codes = [pair.source.code, pair.destination.code].sorted()
            low = codes[0]
            high = codes[1]
        }
    }

    private let byPair: [Key: [ExchangeRateBasis]]

    init(_ rates: [ExchangeRateBasis]) {
        byPair = Dictionary(grouping: rates) { Key($0.pair) }
    }

    func candidates(for pair: CurrencyPair) -> [ExchangeRateBasis] { byPair[Key(pair)] ?? [] }

    static func == (lhs: Self, rhs: Self) -> Bool { true }

    func hash(into hasher: inout Hasher) {}
}

public enum ExchangeSelection {
    public static func select(
        pair: CurrencyPair, asOf: FinancialDate, rates: [ExchangeRateBasis],
        policy: ExchangeSelectionPolicy? = nil
    ) throws -> SelectedExchangeRate? {
        try PlanningValidation.unique(rates.map(\.id))
        return try select(pair: pair, asOf: asOf, validatedRates: rates, policy: policy)
    }

    /// Selects from rates whose observation IDs the caller already proved unique, for example an immutable context.
    static func select(
        pair: CurrencyPair, asOf: FinancialDate, validatedRates rates: [ExchangeRateBasis],
        policy: ExchangeSelectionPolicy? = nil
    ) throws -> SelectedExchangeRate? {
        let selectedPolicy = try policy ?? ExchangeSelectionPolicy()
        var best: ExchangeRateBasis?
        for rate in rates where isEligible(rate, pair: pair, asOf: asOf, policy: selectedPolicy) {
            if let current = best, !precedes(rate, current, pair: pair, policy: selectedPolicy) { continue }
            best = rate
        }
        guard let best else { return nil }
        let result = try resolved(best, pair: pair)
        for rate in rates where rate.id != best.id && rate.provenance.date == best.provenance.date {
            guard isEligible(rate, pair: pair, asOf: asOf, policy: selectedPolicy),
                (rate.pair == pair) == (best.pair == pair)
            else { continue }
            if selectedPolicy.preferManual, rate.provenance.manualOverride != best.provenance.manualOverride {
                continue
            }
            guard try resolved(rate, pair: pair).multiplier == result.multiplier else {
                throw DomainValidationError.conflict
            }
        }
        return result
    }

    private static func isEligible(
        _ rate: ExchangeRateBasis, pair: CurrencyPair, asOf: FinancialDate, policy: ExchangeSelectionPolicy
    ) -> Bool {
        let matches =
            rate.pair == pair
            || (rate.pair.source == pair.destination && rate.pair.destination == pair.source)
        return matches && rate.provenance.date <= asOf
            && (policy.allowedSource.map { sourceMatches(source: rate.provenance.source, allowed: $0) } ?? true)
            && (policy.maximumAgeDays.map { rate.provenance.date.days(to: asOf) <= $0 } ?? true)
    }

    /// The selection order: the latest date, then manual first when preferred, then a direct quote before an
    /// inverted one, then the lower observation ID. An older manual rate never beats a newer feed rate.
    private static func precedes(
        _ lhs: ExchangeRateBasis, _ rhs: ExchangeRateBasis, pair: CurrencyPair, policy: ExchangeSelectionPolicy
    ) -> Bool {
        if lhs.provenance.date != rhs.provenance.date { return lhs.provenance.date > rhs.provenance.date }
        if policy.preferManual, lhs.provenance.manualOverride != rhs.provenance.manualOverride {
            return lhs.provenance.manualOverride
        }
        if (lhs.pair == pair) != (rhs.pair == pair) { return lhs.pair == pair }
        return lhs.id.rawValue.uuidString < rhs.id.rawValue.uuidString
    }

    /// An allowed source without `:` names the source part of a provenance such as `nbg:officialReference/NBG`;
    /// an allowed source with `:` must equal the whole provenance source.
    private static func sourceMatches(source: String, allowed: String) -> Bool {
        source == allowed || (!allowed.contains(":") && source.prefix(while: { $0 != ":" }) == allowed)
    }

    private static func resolved(_ rate: ExchangeRateBasis, pair: CurrencyPair) throws -> SelectedExchangeRate {
        let inverted = rate.pair != pair
        let value = ExactRational(rate.rate)
        return try SelectedExchangeRate(
            observation: rate, inverted: inverted, multiplier: inverted ? ExactRational.one.divided(by: value) : value)
    }
}
