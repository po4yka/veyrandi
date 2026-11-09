public import Foundation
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
    /// whose nominal is not a power of ten has no exact decimal rate and is left out.
    public func latest(_ feed: NativeRateFeed, asOf day: FinancialDate) async throws -> [ExchangeRateBasis] {
        guard let client = clients[feed] else { throw FXError.sourceDisabled }
        let table = try await client.fetch(FXQuery(source: feed.source, period: .latest))
        return try table.observations.compactMap { row -> ExchangeRateBasis? in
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

    /// `value / nominal` when the nominal is 1, 10, 100 and so on, which keeps the rate exact.
    static func perUnit(_ quote: FXQuote) -> ExactDecimal? {
        let nominal = quote.nominal.canonicalString
        guard nominal.first == "1", nominal.dropFirst().allSatisfy({ $0 == "0" }) else { return nil }
        return try? ExactDecimal("\(quote.value.decimalValue / quote.nominal.decimalValue)")
    }
}
