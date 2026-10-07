import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A cache whose save always fails and whose load returns an older table.
struct SaveFailingCache: FXRateCache {
    struct SaveFailure: Error {}
    let older: FXTable
    func load(_ query: FXQuery) async throws -> FXTable? { older }
    func save(_ table: FXTable, for query: FXQuery) async throws { throw SaveFailure() }
}

struct FXCacheFailureTests {
    @Test func failedCacheSaveKeepsTheFreshNetworkTable() async throws {
        let fresh = try FXCacheTests.table(retrievedAt: 20, rows: 2)
        let older = try FXCacheTests.table(retrievedAt: 10, rows: 1)
        let service = try FXRateService(
            providers: [FXApplicationProvider(table: fresh, fails: false)],
            cache: SaveFailingCache(older: older), enabledSources: [.nbg])
        let read = try await service.read(
            FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        #expect(read.origin == .network)
        #expect(read.refreshError == nil)
        #expect(read.table.observations.count == 2)
    }
}

/// A provider that always throws the given error.
struct FailingProvider: FXRateProvider {
    let source: FXSource = .nbg
    let error: any Error
    func fetch(_ query: FXQuery) async throws -> FXTable { throw error }
}

/// A cache whose load always throws.
struct LoadFailingCache: FXRateCache {
    struct LoadFailure: Error {}
    func load(_ query: FXQuery) async throws -> FXTable? { throw LoadFailure() }
    func save(_ table: FXTable, for query: FXQuery) async throws {}
}

/// A cache whose load waits until the test opens the gate, then returns the stored table.
actor GatedLoadCache: FXRateCache {
    private let stored: FXTable
    private var entered = false
    private var waiter: CheckedContinuation<Void, Never>?

    init(stored: FXTable) { self.stored = stored }

    func load(_ query: FXQuery) async throws -> FXTable? {
        entered = true
        await withCheckedContinuation { waiter = $0 }
        return stored
    }
    func save(_ table: FXTable, for query: FXQuery) async throws {}

    func waitUntilLoading() async {
        while !entered { await Task.yield() }
    }
    func release() {
        waiter?.resume()
        waiter = nil
    }
}

struct FXFailureMappingTests {
    struct Untyped: Error {}

    @Test func untypedProviderErrorIsAnInvalidResponse() async throws {
        let service = try FXRateService(
            providers: [FailingProvider(error: Untyped())], cache: FXMemoryCache(), enabledSources: [.nbg])
        await #expect(throws: FXError.invalidResponse) {
            try await service.read(FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        }
    }

    @Test func typedProviderErrorSurvivesAFailingCacheLoad() async throws {
        let service = try FXRateService(
            providers: [FailingProvider(error: FXError.quotaExceeded)],
            cache: LoadFailingCache(), enabledSources: [.nbg])
        await #expect(throws: FXError.quotaExceeded) {
            try await service.read(FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        }
    }

    @Test func cancellationDuringTheCacheFallbackDoesNotReturnTheCachedTable() async throws {
        let cache = GatedLoadCache(stored: try FXCacheTests.table(retrievedAt: 10))
        let service = try FXRateService(
            providers: [FailingProvider(error: FXError.transport)], cache: cache, enabledSources: [.nbg])
        let reader = Task {
            try await service.read(FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        }
        await cache.waitUntilLoading()
        reader.cancel()
        await cache.release()
        await #expect(throws: CancellationError.self) { try await reader.value }
    }
}
