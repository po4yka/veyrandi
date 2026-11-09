public import Foundation
public import VeyrandiCore

/// An official central-bank feed that the person can turn on (owner decision 2026-11-09). A request goes only to
/// that bank, with no key, and sends no financial data. Each feed needs a rights check before release.
public enum NativeRateFeed: String, CaseIterable, Hashable, Sendable {
    case nbg, ecb, cbr

    /// The bank's own currency: each rate of the feed is against it.
    public var currency: Currency {
        switch self {
        case .nbg: .gel
        case .ecb: .eur
        case .cbr: .rub
        }
    }

    public var source: FXSource {
        switch self {
        case .nbg: .nbg
        case .ecb: .ecb
        case .cbr: .cbr
        }
    }

    /// The host that receives the request, for the disclosure.
    public var host: String {
        switch self {
        case .nbg: "nbg.gov.ge"
        case .ecb: "www.ecb.europa.eu"
        case .cbr: "www.cbr.ru"
        }
    }

    /// The provenance source of each rate of this feed. It is never "Manual".
    public var provenance: String {
        switch self {
        case .nbg: "National Bank of Georgia"
        case .ecb: "European Central Bank"
        case .cbr: "Bank of Russia"
        }
    }

    /// The page that the attribution names. The ECB requires the attribution with its rates.
    public var attributionURL: URL? {
        switch self {
        case .ecb:
            URL(
                string: "https://www.ecb.europa.eu/stats/policy_and_exchange_rates/"
                    + "euro_reference_exchange_rates/html/index.en.html")
        case .nbg, .cbr: nil
        }
    }
}

/// Reads the latest official table of a feed as rate bases against the feed currency.
public protocol NativeRateFeedReader: Sendable {
    func latest(_ feed: NativeRateFeed, asOf day: FinancialDate) async throws -> [ExchangeRateBasis]
}

public extension NativeCurrencyPreferences {
    /// True when the rate came from `feed`: not manual, with the feed's provenance.
    static func isFeedRate(_ rate: ExchangeRateBasis, of feed: NativeRateFeed) -> Bool {
        !rate.provenance.manualOverride && rate.provenance.source == feed.provenance
            && (rate.pair.source == feed.currency || rate.pair.destination == feed.currency)
    }
}
