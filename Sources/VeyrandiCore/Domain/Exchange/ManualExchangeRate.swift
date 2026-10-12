public import Foundation

extension ExchangeRateBasis {
    public static func manual(
        pair: CurrencyPair, rate: ExactDecimal, date: FinancialDate, observedAt: Date? = nil,
        id: EntityID<ExchangeRateBasis> = .init()
    ) throws -> Self {
        try Self(
            id: id, pair: pair, rate: rate,
            provenance: RateProvenance(source: "Manual", date: date, observedAt: observedAt, manualOverride: true))
    }

    public static func manual(
        pair: CurrencyPair, rate: String, date: FinancialDate, observedAt: Date? = nil,
        id: EntityID<ExchangeRateBasis> = .init()
    ) throws -> Self {
        try manual(pair: pair, rate: ExactDecimal(rate), date: date, observedAt: observedAt, id: id)
    }
}
