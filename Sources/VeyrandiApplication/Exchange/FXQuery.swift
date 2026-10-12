public import VeyrandiCore

public enum FXPeriod: Hashable, Sendable {
    case latest
    case date(FinancialDate)
    case range(FinancialDateRange)
}

public enum FXVariant: Hashable, Sendable {
    case standard
    case provider(String)
    case tbcOfficial
}

/// Identity of one provider response. Providers never read the currency set, so it is not part of the key.
public struct FXCacheKey: Hashable, Sendable {
    public let source: FXSource
    public let period: FXPeriod
    public let variant: FXVariant
}

public struct FXQuery: Hashable, Sendable {
    public let source: FXSource
    public let period: FXPeriod
    public let currencies: Set<String>
    public let variant: FXVariant

    public var cacheKey: FXCacheKey { FXCacheKey(source: source, period: period, variant: variant) }

    public init(
        source: FXSource, period: FXPeriod = .latest,
        currencies: Set<String> = ["USD", "EUR", "RUB", "GEL"], variant: FXVariant = .standard
    ) throws {
        guard !currencies.isEmpty, currencies.count <= 200 else { throw FXError.invalidRequest }
        for code in currencies { _ = try Currency(code: code) }
        var variant = variant
        if case .provider(let name) = variant {
            guard source == .frankfurter, !name.isEmpty, name.count <= 40,
                name.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0) })
            else {
                throw FXError.invalidRequest
            }
            variant = .provider(name.uppercased())
        }
        if variant == .tbcOfficial, source != .tbc { throw FXError.invalidRequest }
        if case .range(let range) = period, range.start.days(to: range.end) > 365 { throw FXError.resourceLimit }
        self.source = source; self.period = period; self.currencies = currencies; self.variant = variant
    }
}

public protocol FXRateProvider: Sendable {
    var source: FXSource { get }
    func fetch(_ query: FXQuery) async throws -> FXTable
}
