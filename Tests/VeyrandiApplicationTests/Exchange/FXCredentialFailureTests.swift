import Testing
import VeyrandiApplication
import VeyrandiCore

/// A locked credential store must reach the caller as itself, never as a rejected key or a transport fault.
struct FXCredentialFailureTests {
    @Test func lockedStoreWithoutACacheIsThrownUnchanged() async throws {
        let service = try FXRateService(
            providers: [FailingProvider(error: FXError.credentialStoreUnavailable)],
            cache: FXMemoryCache(), enabledSources: [.nbg])
        await #expect(throws: FXError.credentialStoreUnavailable) {
            try await service.read(FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        }
    }

    @Test func lockedStoreWithACachedTableIsTheRefreshError() async throws {
        let cache = try FXMemoryCache()
        try await cache.save(FXCacheTests.table(retrievedAt: 10), for: FXCacheTests.query())
        let service = try FXRateService(
            providers: [FailingProvider(error: FXError.credentialStoreUnavailable)],
            cache: cache, enabledSources: [.nbg])
        let read = try await service.read(
            FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        #expect(read.origin == .cache)
        #expect(read.refreshError == .credentialStoreUnavailable)
        #expect(read.refreshError != .unauthorized)
        #expect(read.refreshError != .transport)
    }

    @Test func rejectedKeyWithACachedTableStaysUnauthorized() async throws {
        let cache = try FXMemoryCache()
        try await cache.save(FXCacheTests.table(retrievedAt: 10), for: FXCacheTests.query())
        let service = try FXRateService(
            providers: [FailingProvider(error: FXError.unauthorized)], cache: cache, enabledSources: [.nbg])
        let read = try await service.read(
            FXCacheTests.query(), asOf: FXCacheTests.day(), policy: FXReadPolicy())
        #expect(read.refreshError == .unauthorized)
    }
}
