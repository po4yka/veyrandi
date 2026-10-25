import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A memory cache that counts the save calls the service makes.
actor RecordingCache: FXRateCache {
    private let inner: FXMemoryCache
    private(set) var saveCount = 0

    init() throws { inner = try FXMemoryCache() }

    func load(_ query: FXQuery) async throws -> FXTable? { await inner.load(query) }
    func save(_ table: FXTable, for query: FXQuery) async throws {
        saveCount += 1
        try await inner.save(table, for: query)
    }
}

/// Every path through which a refresh can write the cache, driven through the public service.
struct FXCacheWritePathTests {
    @Test func failedRefreshWritesNothingAndLeavesTheCachedTable() async throws {
        let cache = try RecordingCache()
        let good = try FXCacheTests.table(retrievedAt: 10, rows: 2)
        try await cache.save(good, for: FXCacheTests.query())
        let seeded = await cache.saveCount
        let service = try FXRateService(
            providers: [FailingProvider(error: FXError.transport)], cache: cache, enabledSources: [.nbg])
        let read = try await service.read(
            FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        #expect(read.origin == .cache)
        #expect(await cache.saveCount == seeded)
        #expect(try await cache.load(FXCacheTests.query()) == good)
    }

    @Test func tableOfAnotherSourceIsNotSavedAndIsNotAResult() async throws {
        let cache = try RecordingCache()
        let foreign = try FXCacheTests.table(retrievedAt: 10, source: .ecb)
        let service = try FXRateService(
            providers: [StaticProvider(source: .nbg, table: foreign)], cache: cache, enabledSources: [.nbg])
        await #expect(throws: FXError.invalidResponse) {
            try await service.read(FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        }
        #expect(await cache.saveCount == 0)
        #expect(try await cache.load(FXCacheTests.query()) == nil)
    }

    @Test func olderRefreshResultDoesNotReplaceTheNewerCachedTable() async throws {
        let cache = try FXMemoryCache()
        let newer = try FXCacheTests.table(retrievedAt: 20, rows: 2)
        try await cache.save(newer, for: FXCacheTests.query())
        let provider = ScriptedProvider(results: [
            .success(try FXCacheTests.table(retrievedAt: 10, rows: 1)), .failure(.transport),
        ])
        let service = try FXRateService(providers: [provider], cache: cache, enabledSources: [.nbg])
        let day = try FXCacheTests.day()
        let first = try await service.read(FXCacheTests.query(), asOf: day, policy: FXReadPolicy())
        #expect(first.origin == .network)
        let second = try await service.read(FXCacheTests.query(), asOf: day, policy: FXReadPolicy())
        #expect(second.origin == .cache)
        #expect(second.table.retrievedAt == newer.retrievedAt)
        #expect(second.table.observations.count == 2)
    }

    @Test func emptyRefreshResultDoesNotReplaceCachedObservations() async throws {
        let cache = try FXMemoryCache()
        try await cache.save(FXCacheTests.table(retrievedAt: 10, rows: 2), for: FXCacheTests.query())
        let provider = ScriptedProvider(results: [
            .success(try FXCacheTests.table(retrievedAt: 20, rows: 0)), .failure(.transport),
        ])
        let service = try FXRateService(providers: [provider], cache: cache, enabledSources: [.nbg])
        let day = try FXCacheTests.day()
        let first = try await service.read(FXCacheTests.query(), asOf: day, policy: FXReadPolicy())
        #expect(first.origin == .network)
        #expect(first.table.observations.isEmpty)
        let second = try await service.read(FXCacheTests.query(), asOf: day, policy: FXReadPolicy())
        #expect(second.origin == .cache)
        #expect(second.table.observations.count == 2)
    }
}
