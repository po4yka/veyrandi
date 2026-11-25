public import Foundation
public import VeyrandiCore

public enum NativeRateFeed: String, CaseIterable, Hashable, Sendable {
    case nbg, ecb, cbr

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

    public var host: String {
        switch self {
        case .nbg: "nbg.gov.ge"
        case .ecb: "www.ecb.europa.eu"
        case .cbr: "www.cbr.ru"
        }
    }

    public var provenance: String {
        switch self {
        case .nbg: "National Bank of Georgia"
        case .ecb: "European Central Bank"
        case .cbr: "Bank of Russia"
        }
    }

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

public protocol NativeRateFeedReader: Sendable {
    func latest(_ feed: NativeRateFeed, asOf day: FinancialDate) async throws -> [ExchangeRateBasis]
}

public extension NativeCurrencyPreferences {
    static func isFeedRate(_ rate: ExchangeRateBasis, of feed: NativeRateFeed) -> Bool {
        !rate.provenance.manualOverride && rate.provenance.source == feed.provenance
            && (rate.pair.source == feed.currency || rate.pair.destination == feed.currency)
    }
}
