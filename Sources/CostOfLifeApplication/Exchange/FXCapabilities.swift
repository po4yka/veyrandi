import CostOfLifeCore

public struct FXCapabilities: Hashable, Sendable {
    public let source: FXSource
    public let requiresCredential: Bool
    public let supportsDate: Bool
    public let supportsRange: Bool
    public let attributionURL: String
    public let rightsRequireReview: Bool

    public var rateKinds: Set<FXRateKind> {
        if source == .tbc { return [.officialReference, .bankBuy, .bankSell] }
        if source == .frankfurter { return [.officialReference, .blendedReference] }
        if source == .treasury { return [.reporting] }
        if source == .currencyAPI { return [.unspecified] }
        if [.nbg, .cbr, .ecb, .federalReserve].contains(source) { return [.officialReference] }
        return [.indicativeMidpoint]
    }

    public static var registry: [Self] { FXSource.allCases.map(describe) }

    public static func describe(_ source: FXSource) -> Self {
        let latestOnly: Set<FXSource> = [.exchangeRateOpen, .tbc]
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
            supportsDate: !latestOnly.contains(source), supportsRange: !latestOnly.contains(source),
            attributionURL: links[source] ?? "", rightsRequireReview: true)
    }

    public func supportsHistory(variant: FXVariant) -> Bool {
        supportsDate || (source == .tbc && variant == .tbcOfficial)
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
