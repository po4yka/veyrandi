import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct FXCacheTests {
    static func day() throws -> FinancialDate { try FinancialDate(year: 2026, month: 10, day: 2) }

    static func table(
        retrievedAt: Double, source: FXSource = .nbg, rows: Int = 1
    ) throws -> FXTable {
        let codes = ["USD", "EUR", "GBP", "CHF"]
        let observations = try (0..<rows).map { index in
            FXObservation(
                source: source,
                quote: try FXQuote(base: codes[index], quote: "GEL", value: ExactDecimal("2.6")),
                evidence: try FXEvidence(provider: "NBG", referenceDate: day(), kind: .officialReference))
        }
        return try FXTable(
            source: source, observations: observations, retrievedAt: Date(timeIntervalSince1970: retrievedAt))
    }

    static func query(_ currencies: Set<String> = ["USD", "GEL"], day offset: Int = 0) throws -> FXQuery {
        try FXQuery(source: .nbg, period: .date(Self.day().adding(days: offset)), currencies: currencies)
    }

    @Test func queriesThatDifferOnlyInCurrenciesShareOneSlot() async throws {
        let cache = try FXMemoryCache(capacity: 1)
        let first = try Self.table(retrievedAt: 10)
        try await cache.save(first, for: Self.query(["USD", "GEL"]))
        try await cache.save(try Self.table(retrievedAt: 20), for: Self.query(["USD", "GEL", "EUR"]))
        let loaded = try await cache.load(Self.query(["GBP", "GEL"]))
        #expect(loaded?.retrievedAt == Date(timeIntervalSince1970: 20))
    }

    @Test func clearingRemovesEveryCachedKeyAndAllowsNewEvidence() async throws {
        let cache = try FXMemoryCache(capacity: 2)
        let firstQuery = try Self.query(day: 0)
        let secondQuery = try Self.query(day: 1)
        let first = try Self.table(retrievedAt: 10)
        let second = try Self.table(retrievedAt: 20)
        try await cache.save(first, for: firstQuery)
        try await cache.save(second, for: secondQuery)
        try #require(await cache.load(firstQuery) == first)
        try #require(await cache.load(secondQuery) == second)

        await cache.removeAll()

        #expect(await cache.load(firstQuery) == nil)
        #expect(await cache.load(secondQuery) == nil)
        let replacement = try Self.table(retrievedAt: 1, rows: 2)
        try await cache.save(replacement, for: firstQuery)
        #expect(await cache.load(firstQuery) == replacement)
        #expect(await cache.load(secondQuery) == nil)
    }

    @Test func offlineFallbackServesAWiderCurrencySet() async throws {
        let cache = try FXMemoryCache()
        let table = try Self.table(retrievedAt: 10)
        try await cache.save(table, for: Self.query(["USD", "GEL"]))
        let service = try FXRateService(
            providers: [FXApplicationProvider(table: table, fails: true)], cache: cache, enabledSources: [.nbg])
        let read = try await service.read(
            Self.query(["USD", "GEL", "EUR"]), asOf: Self.day(), policy: FXReadPolicy())
        #expect(read.origin == .cache)
        #expect(read.missingCurrencies == ["EUR"])
    }

    @Test(arguments: [0, 1001, -1]) func invalidCapacityIsRejected(capacity: Int) {
        #expect(throws: FXError.invalidRequest) { try FXMemoryCache(capacity: capacity) }
    }

    @Test(arguments: [1, 1000]) func boundaryCapacityIsAccepted(capacity: Int) throws {
        _ = try FXMemoryCache(capacity: capacity)
    }

    @Test func tableOfAnotherSourceIsRejected() async throws {
        let cache = try FXMemoryCache()
        let foreign = try Self.table(retrievedAt: 1, source: .ecb)
        await #expect(throws: FXError.invalidResponse) { try await cache.save(foreign, for: Self.query()) }
        #expect(try await cache.load(Self.query()) == nil)
    }

    @Test func olderTableDoesNotReplaceANewerOne() async throws {
        let cache = try FXMemoryCache()
        try await cache.save(Self.table(retrievedAt: 20), for: Self.query())
        try await cache.save(Self.table(retrievedAt: 10), for: Self.query())
        #expect(try await cache.load(Self.query())?.retrievedAt == Date(timeIntervalSince1970: 20))
    }

    @Test func overwritingAKeyEvictsNothing() async throws {
        let cache = try FXMemoryCache(capacity: 2)
        try await cache.save(Self.table(retrievedAt: 1), for: Self.query(day: 0))
        try await cache.save(Self.table(retrievedAt: 2), for: Self.query(day: 1))
        try await cache.save(Self.table(retrievedAt: 3), for: Self.query(day: 1))
        try await cache.save(Self.table(retrievedAt: 0), for: Self.query(day: 0))
        #expect(try await cache.load(Self.query(day: 0))?.retrievedAt == Date(timeIntervalSince1970: 1))
        #expect(try await cache.load(Self.query(day: 1))?.retrievedAt == Date(timeIntervalSince1970: 3))
    }

    @Test func fullCacheEvictsTheLeastRecentlyUsedEntryEvenWhenRetrievalTimesAreEqual() async throws {
        for _ in 0..<50 {
            let cache = try FXMemoryCache(capacity: 3)
            for offset in 0..<3 { try await cache.save(Self.table(retrievedAt: 5), for: Self.query(day: offset)) }
            _ = try await cache.load(Self.query(day: 0))
            try await cache.save(Self.table(retrievedAt: 5), for: Self.query(day: 3))
            #expect(try await cache.load(Self.query(day: 1)) == nil)
            #expect(try await cache.load(Self.query(day: 0)) != nil)
            #expect(try await cache.load(Self.query(day: 2)) != nil)
            #expect(try await cache.load(Self.query(day: 3)) != nil)
        }
    }

    @Test func recentlyLoadedEntrySurvivesEvictionDespiteAnOlderRetrievalTime() async throws {
        let cache = try FXMemoryCache(capacity: 2)
        try await cache.save(Self.table(retrievedAt: 1), for: Self.query(day: 0))
        try await cache.save(Self.table(retrievedAt: 2), for: Self.query(day: 1))
        _ = try await cache.load(Self.query(day: 0))
        try await cache.save(Self.table(retrievedAt: 3), for: Self.query(day: 2))
        #expect(try await cache.load(Self.query(day: 0)) != nil)
        #expect(try await cache.load(Self.query(day: 1)) == nil)
    }

    @Test func ignoredOlderSaveIntoAFullCacheEvictsNothing() async throws {
        let cache = try FXMemoryCache(capacity: 2)
        try await cache.save(Self.table(retrievedAt: 5), for: Self.query(day: 0))
        try await cache.save(Self.table(retrievedAt: 6), for: Self.query(day: 1))
        try await cache.save(Self.table(retrievedAt: 1), for: Self.query(day: 1))
        #expect(try await cache.load(Self.query(day: 0)) != nil)
        #expect(try await cache.load(Self.query(day: 1))?.retrievedAt == Date(timeIntervalSince1970: 6))
    }

    @Test func emptyTableDoesNotReplaceCachedEvidence() async throws {
        let cache = try FXMemoryCache()
        try await cache.save(Self.table(retrievedAt: 10), for: Self.query())
        try await cache.save(Self.table(retrievedAt: 20, rows: 0), for: Self.query())
        #expect(try await cache.load(Self.query())?.observations.count == 1)
    }

    @Test func emptyTableIsStoredWhenNothingIsCached() async throws {
        let cache = try FXMemoryCache()
        try await cache.save(Self.table(retrievedAt: 20, rows: 0), for: Self.query())
        let loaded = try await cache.load(Self.query())
        #expect(loaded?.observations.isEmpty == true)
    }

    @Test func emptyFetchIsReturnedButDoesNotHideLaterCacheFallback() async throws {
        let cache = try FXMemoryCache()
        let rich = try Self.table(retrievedAt: 10)
        try await cache.save(rich, for: Self.query())
        let provider = ScriptedProvider(results: [
            .success(try Self.table(retrievedAt: 20, rows: 0)), .failure(.transport),
        ])
        let service = try FXRateService(providers: [provider], cache: cache, enabledSources: [.nbg])
        let day = try Self.day()
        let first = try await service.read(Self.query(), asOf: day, policy: FXReadPolicy())
        #expect(first.origin == .network)
        #expect(first.table.observations.isEmpty)
        let second = try await service.read(Self.query(), asOf: day, policy: FXReadPolicy())
        #expect(second.origin == .cache)
        #expect(second.table.observations.count == 1)
    }
}

actor ScriptedProvider: FXRateProvider {
    nonisolated let source: FXSource = .nbg
    private var results: [Result<FXTable, FXError>]
    init(results: [Result<FXTable, FXError>]) { self.results = results }
    func fetch(_ query: FXQuery) throws -> FXTable {
        try results.removeFirst().get()
    }
}
