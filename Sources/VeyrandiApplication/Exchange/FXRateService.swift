import Foundation
public import VeyrandiCore

public protocol FXRateCache: Sendable {
    func load(_ query: FXQuery) async throws -> FXTable?
    func save(_ table: FXTable, for query: FXQuery) async throws
}

public actor FXMemoryCache: FXRateCache {
    private struct Entry {
        var table: FXTable
        var lastUse: UInt64
    }

    private var entries: [FXCacheKey: Entry] = [:]
    private var useCounter: UInt64 = 0
    private let capacity: Int
    public init(capacity: Int = 32) throws {
        guard (1...1000).contains(capacity) else { throw FXError.invalidRequest }; self.capacity = capacity
    }
    public func load(_ query: FXQuery) -> FXTable? {
        let key = query.cacheKey
        guard var entry = entries[key] else { return nil }
        entry.lastUse = nextUse()
        entries[key] = entry
        return entry.table
    }
    public func save(_ table: FXTable, for query: FXQuery) throws {
        guard table.source == query.source else { throw FXError.invalidResponse }
        let key = query.cacheKey
        if let current = entries[key]?.table {
            if current.retrievedAt > table.retrievedAt { return }
            if table.observations.isEmpty, !current.observations.isEmpty { return }
        } else if entries.count >= capacity {
            if let leastRecent = entries.min(by: { $0.value.lastUse < $1.value.lastUse })?.key {
                entries.removeValue(forKey: leastRecent)
            }
        }
        entries[key] = Entry(table: table, lastUse: nextUse())
    }
    public func removeAll() { entries.removeAll() }

    private func nextUse() -> UInt64 {
        useCounter += 1
        return useCounter
    }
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
    private struct InFlight {
        let id: Int
        let task: Task<Void, Never>
        var waiters: [Int: CheckedContinuation<FXTable, any Error>]
    }

    private var inFlight: [FXCacheKey: InFlight] = [:]
    private var nextFlightID = 0
    private var nextWaiterID = 0
    private let providers: [FXSource: any FXRateProvider]
    private let cache: any FXRateCache
    private let enabledSources: Set<FXSource>

    public init(providers: [any FXRateProvider], cache: any FXRateCache, enabledSources: Set<FXSource>) throws {
        guard Set(providers.map(\.source)).count == providers.count else { throw FXError.conflict }
        self.providers = Dictionary(uniqueKeysWithValues: providers.map { ($0.source, $0) })
        self.cache = cache; self.enabledSources = enabledSources
    }
    public func read(_ requested: FXQuery, asOf: FinancialDate, policy: FXReadPolicy) async throws -> FXRead {
        guard enabledSources.contains(requested.source) else { throw FXError.sourceDisabled }
        guard let provider = providers[requested.source] else { throw FXError.unsupported }
        try FXCapabilities.describe(requested.source).validate(requested)
        let query = try Self.bounded(requested, asOf: asOf)
        try Task.checkCancellation()
        let table: FXTable
        let failure: FXError?
        do {
            let fetched = try await sharedFetch(provider, query)
            try Task.checkCancellation()
            guard fetched.source == query.source else { throw FXError.invalidResponse }
            table = try await inForce(fetched, provider: provider, query: query, asOf: asOf)
            failure = nil
        } catch is CancellationError { throw CancellationError() } catch {
            try Task.checkCancellation()
            // An adapter must throw `FXError`. Any other error is a broken reply, not a retryable transport fault.
            let safe = error as? FXError ?? .invalidResponse
            // A failing cache must not replace the provider error the caller needs to see.
            let loaded = policy.allowsOfflineCache ? try? await cache.load(query) : nil
            try Task.checkCancellation()
            guard let cached = loaded, cached.source == query.source else { throw safe }
            table = cached
            failure = safe
        }
        if failure == nil {
            // The cache holds public data. A failed save must not discard rates that were just fetched.
            try? await cache.save(table, for: query)
        }
        return try result(table: table, query: query, asOf: asOf, policy: policy, failure: failure)
    }

    /// The bank day of a dated source can start before the caller's day, so its latest table can hold only rows
    /// after `asOf`. The read then adds the table in force on `asOf`: a caller in any time zone gets a rate, and
    /// the cutoff still keeps every later row out. When the extra read fails, the latest table stays the result.
    private func inForce(
        _ latest: FXTable, provider: any FXRateProvider, query: FXQuery, asOf: FinancialDate
    ) async throws -> FXTable {
        let capabilities = FXCapabilities.describe(query.source)
        guard case .latest = query.period, !capabilities.stampsUTCDay(variant: query.variant),
            capabilities.supportsHistory(variant: query.variant), !latest.observations.isEmpty,
            latest.observations.allSatisfy({ $0.evidence.referenceDate > asOf })
        else { return latest }
        let dated: FXTable
        do {
            dated = try await sharedFetch(
                provider,
                FXQuery(
                    source: query.source, period: .date(asOf), currencies: query.currencies, variant: query.variant))
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            // The latest table is good evidence. A failed extra read must not discard it.
            try Task.checkCancellation()
            return latest
        }
        try Task.checkCancellation()
        guard dated.source == query.source else { return latest }
        // The rows keep their order, so the same two tables give the same merged table.
        return try FXTable(
            source: latest.source,
            observations: latest.observations + dated.observations.filter { !latest.observations.contains($0) },
            retrievedAt: latest.retrievedAt, nextUpdateAt: latest.nextUpdateAt,
            unmapped: latest.unmapped + dated.unmapped.filter { !latest.unmapped.contains($0) })
    }

    /// Rejects a period that starts after `asOf` and clamps a range end to it, so no request asks for the future.
    private static func bounded(_ query: FXQuery, asOf: FinancialDate) throws -> FXQuery {
        switch query.period {
        case .latest:
            return query
        case .date(let day):
            guard day <= asOf else { throw FXError.invalidRequest }
            return query
        case .range(let range):
            guard range.start <= asOf else { throw FXError.invalidRequest }
            guard range.end > asOf else { return query }
            return try FXQuery(
                source: query.source, period: .range(FinancialDateRange(start: range.start, end: asOf)),
                currencies: query.currencies, variant: query.variant)
        }
    }

    /// Joins the fetch already running for this cache key, or starts one. Each waiter holds its own
    /// continuation, so a cancelled caller returns at once while the others keep waiting. The provider task
    /// is cancelled only when every waiter has left.
    private func sharedFetch(_ provider: any FXRateProvider, _ query: FXQuery) async throws -> FXTable {
        let key = query.cacheKey
        nextWaiterID += 1
        let waiterID = nextWaiterID
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<FXTable, any Error>) in
                join(key, waiterID: waiterID, continuation: continuation, provider: provider, query: query)
            }
        } onCancel: {
            Task { await self.leaveFlight(key, waiterID: waiterID) }
        }
    }

    private func join(
        _ key: FXCacheKey, waiterID: Int, continuation: CheckedContinuation<FXTable, any Error>,
        provider: any FXRateProvider, query: FXQuery
    ) {
        // The cancel handler can run before this registration, so check here as well.
        guard !Task.isCancelled else {
            continuation.resume(throwing: CancellationError())
            return
        }
        var flight =
            inFlight[key]
            ?? startFlight(key, provider: provider, query: query)
        flight.waiters[waiterID] = continuation
        inFlight[key] = flight
    }

    private func startFlight(_ key: FXCacheKey, provider: any FXRateProvider, query: FXQuery) -> InFlight {
        nextFlightID += 1
        let id = nextFlightID
        let task = Task {
            let outcome: Result<FXTable, any Error>
            do { outcome = .success(try await provider.fetch(query)) } catch { outcome = .failure(error) }
            self.finishFlight(key, id: id, outcome: outcome)
        }
        return InFlight(id: id, task: task, waiters: [:])
    }

    private func leaveFlight(_ key: FXCacheKey, waiterID: Int) {
        guard var flight = inFlight[key], let continuation = flight.waiters.removeValue(forKey: waiterID) else {
            return
        }
        continuation.resume(throwing: CancellationError())
        if flight.waiters.isEmpty {
            flight.task.cancel()
            inFlight.removeValue(forKey: key)
        } else {
            inFlight[key] = flight
        }
    }

    private func finishFlight(_ key: FXCacheKey, id: Int, outcome: Result<FXTable, any Error>) {
        // A flight that every waiter left was removed already, and its late result is dropped.
        guard let flight = inFlight[key], flight.id == id else { return }
        inFlight.removeValue(forKey: key)
        for continuation in flight.waiters.values { continuation.resume(with: outcome) }
    }

    /// The number of readers now waiting on the fetch for this query. Tests use it to know a reader has joined.
    func waiterCount(for query: FXQuery) -> Int { inFlight[query.cacheKey]?.waiters.count ?? 0 }

    /// A source that stamps the UTC day can be one day ahead of a caller west of UTC. The cutoff follows the
    /// retrieval day but never exceeds `asOf` plus one day, so an old cached table cannot widen it.
    private static func latestCutoff(table: FXTable, query: FXQuery, asOf: FinancialDate) -> FinancialDate {
        guard FXCapabilities.describe(query.source).stampsUTCDay(variant: query.variant) else { return asOf }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let parts = calendar.dateComponents([.year, .month, .day], from: table.retrievedAt)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            let retrievalDay = try? FinancialDate(year: year, month: month, day: day),
            let limit = try? asOf.adding(days: 1)
        else { return asOf }
        return min(max(asOf, retrievalDay), limit)
    }

    private func result(
        table: FXTable, query: FXQuery, asOf: FinancialDate,
        policy: FXReadPolicy, failure: FXError?
    ) throws -> FXRead {
        let cutoff: FinancialDate
        switch query.period {
        case .latest: cutoff = Self.latestCutoff(table: table, query: query, asOf: asOf)
        case .date(let day): cutoff = min(day, asOf)
        case .range(let range): cutoff = min(range.end, asOf)
        }
        let eligible = table.observations.filter { $0.evidence.referenceDate <= cutoff }
        let visible = try FXTable(
            source: table.source, observations: eligible, retrievedAt: table.retrievedAt,
            nextUpdateAt: table.nextUpdateAt, unmapped: table.unmapped)
        var newest: [String: FinancialDate] = [:]
        for row in eligible {
            let freshness = row.evidence.freshnessDate
            for code in [row.quote.base, row.quote.quote] { newest[code] = max(newest[code] ?? freshness, freshness) }
        }
        let missing = query.currencies.subtracting(newest.keys)
        let staleCodes = query.currencies.filter { code in
            newest[code].map { $0.days(to: cutoff) > policy.maximumAgeDays } ?? false
        }
        let stale = !staleCodes.isEmpty
        let availability: FXReadAvailability =
            missing.count == query.currencies.count ? .unavailable : (missing.isEmpty ? .complete : .partial)
        return FXRead(
            cutoff: cutoff, maximumAgeDays: policy.maximumAgeDays, table: visible,
            origin: failure == nil ? .network : .cache, stale: stale,
            staleCurrencies: staleCodes, missingCurrencies: missing, refreshError: failure,
            attributionURL: FXCapabilities.describe(query.source).attributionURL, availability: availability)
    }
}
