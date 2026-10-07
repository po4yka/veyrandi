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
}
