import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

actor RecordingProvider: FXRateProvider {
    nonisolated let source: FXSource = .nbg
    private let table: FXTable
    private(set) var queries: [FXQuery] = []
    init(table: FXTable) { self.table = table }
    func fetch(_ query: FXQuery) throws -> FXTable {
        queries.append(query)
        return table
    }
}

struct FXPeriodBoundsTests {
    struct Fixture {
        let provider: RecordingProvider
        let cache: FXMemoryCache
        let service: FXRateService
        let today: FinancialDate
    }

    func fixture() throws -> Fixture {
        let provider = RecordingProvider(table: try FXCacheTests.table(retrievedAt: 5))
        let cache = try FXMemoryCache()
        let service = try FXRateService(providers: [provider], cache: cache, enabledSources: [.nbg])
        return Fixture(provider: provider, cache: cache, service: service, today: try FXCacheTests.day())
    }

    @Test func dateAfterAsOfIsRejectedBeforeAnyRequest() async throws {
        let fixture = try fixture()
        let (provider, service, today) = (fixture.provider, fixture.service, fixture.today)
        let query = try FXQuery(source: .nbg, period: .date(today.adding(days: 1)))
        await #expect(throws: FXError.invalidRequest) {
            try await service.read(query, asOf: today, policy: FXReadPolicy())
        }
        #expect(await provider.queries.isEmpty)
    }

    @Test func rangeStartingAfterAsOfIsRejectedBeforeAnyRequest() async throws {
        let fixture = try fixture()
        let (provider, service, today) = (fixture.provider, fixture.service, fixture.today)
        let range = try FinancialDateRange(start: today.adding(days: 1), end: today.adding(days: 3))
        let query = try FXQuery(source: .nbg, period: .range(range))
        await #expect(throws: FXError.invalidRequest) {
            try await service.read(query, asOf: today, policy: FXReadPolicy())
        }
        #expect(await provider.queries.isEmpty)
    }

    @Test func dateEqualToAsOfIsAccepted() async throws {
        let fixture = try fixture()
        let (provider, service, today) = (fixture.provider, fixture.service, fixture.today)
        let query = try FXQuery(source: .nbg, period: .date(today))
        let read = try await service.read(query, asOf: today, policy: FXReadPolicy())
        #expect(read.origin == .network)
        #expect(await provider.queries.count == 1)
    }

    @Test func rangeEndingAfterAsOfIsClampedForTheProviderAndTheCache() async throws {
        let fixture = try fixture()
        let (provider, cache, service, today) = (fixture.provider, fixture.cache, fixture.service, fixture.today)
        let start = try today.adding(days: -3)
        let query = try FXQuery(
            source: .nbg, period: .range(FinancialDateRange(start: start, end: today.adding(days: 5))))
        let read = try await service.read(query, asOf: today, policy: FXReadPolicy())
        let clamped = try FXQuery(
            source: .nbg, period: .range(FinancialDateRange(start: start, end: today)))
        #expect(await provider.queries.map(\.period) == [clamped.period])
        #expect(read.cutoff == today)
        #expect(await cache.load(clamped) != nil)
        #expect(await cache.load(query) == nil)
    }
}
