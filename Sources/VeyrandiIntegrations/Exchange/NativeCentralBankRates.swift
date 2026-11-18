import Foundation
public import VeyrandiApplication
public import VeyrandiCore

/// The central-bank feeds of Settings (owner decision 2026-11-09): one keyless request to the chosen bank over
/// the ephemeral HTTPS transport. The request names no account, record or amount.
public struct NativeCentralBankRates: NativeRateFeedReader {
    private let clients: [NativeRateFeed: FXProviderClient]

    public init(clients: [NativeRateFeed: FXProviderClient]) { self.clients = clients }

    /// The shipping clients: one transport per response limit, no credential store.
    public static func live() throws -> NativeCentralBankRates {
        let options = try FXProviderOptions(maximumRequests: 2)
        var clients: [NativeRateFeed: FXProviderClient] = [:]
        for feed in NativeRateFeed.allCases {
            clients[feed] = try FXLiveProviders.make(source: feed.source, options: options)
        }
        return .init(clients: clients)
    }

    /// The latest official table of the bank, each row as the rate of one unit against the bank currency. A row
    /// whose nominal has a prime factor other than 2 and 5 has no exact decimal rate and is left out. A latest
    /// table dated after the local `day` (the bank day started in UTC, not yet here) is followed by a read of
    /// `day`; no rows is a failure.
    public func latest(_ feed: NativeRateFeed, asOf day: FinancialDate) async throws -> [ExchangeRateBasis] {
        guard let client = clients[feed] else { throw FXError.sourceDisabled }
        var rates = try Self.rates(
            feed, asOf: day, from: try await client.fetch(FXQuery(source: feed.source, period: .latest)))
        if rates.isEmpty {
            rates = try Self.rates(
                feed, asOf: day, from: try await client.fetch(FXQuery(source: feed.source, period: .date(day))))
        }
        guard !rates.isEmpty else { throw FXError.unavailable }
        return rates
    }

    private static func rates(
        _ feed: NativeRateFeed, asOf day: FinancialDate, from table: FXTable
    ) throws -> [ExchangeRateBasis] {
        try table.observations.compactMap { row -> ExchangeRateBasis? in
            let quote = row.quote
            guard row.evidence.kind == .officialReference, row.evidence.referenceDate <= day,
                quote.base == feed.currency.code || quote.quote == feed.currency.code,
                let rate = Self.perUnit(quote)
            else { return nil }
            return try ExchangeRateBasis(
                pair: .init(source: Currency(code: quote.base), destination: Currency(code: quote.quote)),
                rate: rate,
                provenance: .init(
                    source: feed.provenance, date: row.evidence.referenceDate, observedAt: table.retrievedAt))
        }
    }

    /// `value / nominal`. The quotient is an exact decimal when the nominal has no prime factor other than 2 and 5:
    /// 1, 10 and 100, and also 5, 20 and 250. Another nominal (3, 7) has no exact decimal rate.
    static func perUnit(_ quote: FXQuote) -> ExactDecimal? {
        guard var rest = Int(quote.nominal.canonicalString), rest > 0 else { return nil }
        for factor in [2, 5] { while rest % factor == 0 { rest /= factor } }
        guard rest == 1 else { return nil }
        return try? ExactDecimal("\(quote.value.decimalValue / quote.nominal.decimalValue)")
    }
}
