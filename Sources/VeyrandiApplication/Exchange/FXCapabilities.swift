public import VeyrandiCore

public struct FXCapabilities: Hashable, Sendable {
    public let source: FXSource
    public let requiresCredential: Bool
    public let attributionURL: String
    public let rightsRequireReview: Bool

    public func rateKinds(variant: FXVariant) -> Set<FXRateKind> {
        switch (source, variant) {
        case (.tbc, .tbcOfficial): return [.officialReference]
        case (.tbc, _): return [.bankBuy, .bankSell]
        case (.frankfurter, .provider): return [.officialReference]
        case (.frankfurter, _): return [.blendedReference]
        case (.treasury, _): return [.reporting]
        case (.currencyAPI, _): return [.unspecified]
        case (.nbg, _), (.cbr, _), (.ecb, _), (.federalReserve, _): return [.officialReference]
        default: return [.indicativeMidpoint]
        }
    }

    public static var registry: [Self] { FXSource.allCases.map(describe) }

    public static func describe(_ source: FXSource) -> Self {
        let publicSources: Set<FXSource> = [
            .nbg, .cbr, .ecb, .frankfurter, .exchangeRateOpen, .federalReserve, .treasury,
        ]
        let links: [FXSource: String] = [
            .nbg: "https://nbg.gov.ge/en/monetary-policy/currency",
            .cbr: "https://www.cbr.ru/currency_base/daily/",
            .ecb:
                "https://www.ecb.europa.eu/stats/"
                + "policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html",
            .frankfurter: "https://frankfurter.dev/", .exchangeRateOpen: "https://www.exchangerate-api.com/",
            .exchangeRatePaid: "https://www.exchangerate-api.com/",
            .openExchangeRates: "https://openexchangerates.org/",
            .currencyAPI: "https://currencyapi.com/", .exchangeRateHost: "https://exchangerate.host/",
            .federalReserve: "https://www.federalreserve.gov/releases/h10/",
            .treasury: "https://fiscaldata.treasury.gov/", .tbc: "https://developers.tbcbank.ge/",
        ]
        return Self(
            source: source, requiresCredential: !publicSources.contains(source),
            attributionURL: links[source] ?? "", rightsRequireReview: true)
    }

    public func supportsHistory(variant: FXVariant) -> Bool {
        switch source {
        case .exchangeRateOpen: return false
        case .tbc: return variant == .tbcOfficial
        default: return true
        }
    }

    /// True when the adapter stamps rows with the UTC day of an instant or of the retrieval time.
    public func stampsUTCDay(variant: FXVariant) -> Bool {
        switch source {
        case .exchangeRateOpen, .exchangeRatePaid, .openExchangeRates, .currencyAPI, .exchangeRateHost: return true
        case .tbc: return variant != .tbcOfficial
        default: return false
        }
    }

    public func validate(_ query: FXQuery) throws {
        guard query.source == source else { throw FXError.invalidRequest }
        if case .date = query.period, !supportsHistory(variant: query.variant) { throw FXError.unsupported }
        if case .range = query.period, !supportsHistory(variant: query.variant) { throw FXError.unsupported }
    }
}

public protocol FXCredentialStore: Sendable {
    func credential(for source: FXSource) async throws -> String?
}
