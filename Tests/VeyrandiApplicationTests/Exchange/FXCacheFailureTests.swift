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
