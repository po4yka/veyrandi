import Foundation
import VeyrandiCore

public protocol FXRateCache: Sendable {
    func load(_ query: FXQuery) async throws -> FXTable?
    func save(_ table: FXTable, for query: FXQuery) async throws
}

public actor FXMemoryCache: FXRateCache {
    private var tables: [FXCacheKey: FXTable] = [:]
    private let capacity: Int
    public init(capacity: Int = 32) throws {
        guard (1...1000).contains(capacity) else { throw FXError.invalidRequest }; self.capacity = capacity
    }
    public func load(_ query: FXQuery) -> FXTable? { tables[query.cacheKey] }
    public func save(_ table: FXTable, for query: FXQuery) throws {
        guard table.source == query.source else { throw FXError.invalidResponse }
        if tables.count >= capacity, tables[query.cacheKey] == nil {
            let oldest = tables.min { $0.value.retrievedAt < $1.value.retrievedAt }?.key
            if let oldest { tables.removeValue(forKey: oldest) }
        }
        if let current = tables[query.cacheKey], current.retrievedAt > table.retrievedAt { return }
        tables[query.cacheKey] = table
    }
    public func removeAll() { tables.removeAll() }
}

public enum FXReadOrigin: Sendable { case network, cache }
public enum FXReadAvailability: Sendable { case complete, partial, unavailable }
public struct FXRead: Sendable {
    public let cutoff: FinancialDate
    public let maximumAgeDays: Int
    public let table: FXTable
    public let origin: FXReadOrigin
    public let stale: Bool
    public let staleCurrencies: Set<String>
    public let missingCurrencies: Set<String>
    public let refreshError: FXError?
    public let attributionURL: String
    public let availability: FXReadAvailability
}

public struct FXReadPolicy: Sendable {
    public let maximumAgeDays: Int
    public let allowsOfflineCache: Bool
    public init(maximumAgeDays: Int = 4, allowsOfflineCache: Bool = true) throws {
        guard (0...3660).contains(maximumAgeDays) else { throw FXError.invalidRequest }
        self.maximumAgeDays = maximumAgeDays; self.allowsOfflineCache = allowsOfflineCache
    }
}

public actor FXRateService {
    private let providers: [FXSource: any FXRateProvider]
    private let cache: any FXRateCache
    private let enabledSources: Set<FXSource>

    public init(providers: [any FXRateProvider], cache: any FXRateCache, enabledSources: Set<FXSource>) throws {
        guard Set(providers.map(\.source)).count == providers.count else { throw FXError.conflict }
        self.providers = Dictionary(uniqueKeysWithValues: providers.map { ($0.source, $0) })
        self.cache = cache; self.enabledSources = enabledSources
    }
    public func read(_ query: FXQuery, asOf: FinancialDate, policy: FXReadPolicy) async throws -> FXRead {
        guard enabledSources.contains(query.source) else { throw FXError.sourceDisabled }
        guard let provider = providers[query.source] else { throw FXError.unsupported }
        try FXCapabilities.describe(query.source).validate(query)
        try Task.checkCancellation()
        do {
            let table = try await provider.fetch(query)
            try Task.checkCancellation()
            guard table.source == query.source else { throw FXError.invalidResponse }
            try await cache.save(table, for: query)
            return result(table: table, query: query, asOf: asOf, policy: policy, failure: nil)
        } catch is CancellationError { throw CancellationError() } catch {
            try Task.checkCancellation()
            let safe = error as? FXError ?? .transport
            guard policy.allowsOfflineCache, let table = try await cache.load(query), table.source == query.source
            else {
                throw safe
            }
            return result(table: table, query: query, asOf: asOf, policy: policy, failure: safe)
        }
    }

    private func result(
        table: FXTable, query: FXQuery, asOf: FinancialDate,
        policy: FXReadPolicy, failure: FXError?
    ) -> FXRead {
        let cutoff: FinancialDate
        switch query.period {
        case .latest: cutoff = asOf
        case .date(let day): cutoff = min(day, asOf)
        case .range(let range): cutoff = min(range.end, asOf)
        }
        let eligible = table.observations.filter { $0.evidence.referenceDate <= cutoff }
        let codes = Set(eligible.flatMap { [$0.quote.base, $0.quote.quote] })
        let missing = query.currencies.subtracting(codes)
        let staleCodes = query.currencies.filter { code in
            let latest = eligible.filter { $0.quote.base == code || $0.quote.quote == code }
                .map(\.evidence.referenceDate).max()
            return latest.map { $0.days(to: cutoff) > policy.maximumAgeDays } ?? false
        }
        let stale = !staleCodes.isEmpty
        let availability: FXReadAvailability =
            eligible.isEmpty ? .unavailable : (missing.isEmpty ? .complete : .partial)
        return FXRead(
            cutoff: cutoff, maximumAgeDays: policy.maximumAgeDays, table: table,
            origin: failure == nil ? .network : .cache, stale: stale,
            staleCurrencies: staleCodes, missingCurrencies: missing, refreshError: failure,
            attributionURL: FXCapabilities.describe(query.source).attributionURL, availability: availability)
    }
}
