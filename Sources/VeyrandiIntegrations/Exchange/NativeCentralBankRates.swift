public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeCentralBankRates: NativeRateFeedReader {
    private let clients: [NativeRateFeed: FXProviderClient]

    public init(clients: [NativeRateFeed: FXProviderClient]) { self.clients = clients }

    public static func live(now: @escaping @Sendable () -> Date) throws -> NativeCentralBankRates {
        let options = try FXProviderOptions(maximumRequests: 2)
        var clients: [NativeRateFeed: FXProviderClient] = [:]
        for feed in NativeRateFeed.allCases {
            clients[feed] = try FXLiveProviders.make(source: feed.source, options: options, now: now)
        }
        return .init(clients: clients)
    }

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

    static func perUnit(_ quote: FXQuote) -> ExactDecimal? {
        guard var rest = Int(quote.nominal.canonicalString), rest > 0 else { return nil }
        for factor in [2, 5] { while rest % factor == 0 { rest /= factor } }
        guard rest == 1 else { return nil }
        return ExactDecimal(exactly: "\(quote.value.decimalValue / quote.nominal.decimalValue)")
    }
}
