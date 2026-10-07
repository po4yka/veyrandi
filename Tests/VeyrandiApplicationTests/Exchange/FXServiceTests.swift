import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct FXApplicationProvider: FXRateProvider {
    let source: FXSource = .nbg
    let table: FXTable
    let fails: Bool
    func fetch(_ query: FXQuery) async throws -> FXTable {
        if fails { throw FXError.transport }; return table
    }
}

struct FXServiceTests {
    @Test func offlineCachePreservesDate() async throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 2)
        let row = FXObservation(
            source: .nbg,
            quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.6")),
            evidence: try FXEvidence(provider: "NBG", referenceDate: day, kind: .officialReference))
        let table = try FXTable(source: .nbg, observations: [row], retrievedAt: Date(timeIntervalSince1970: 0))
        let cache = try FXMemoryCache()
        let query = try FXQuery(source: .nbg, currencies: ["USD", "GEL", "EUR"])
        try await cache.save(table, for: query)
        let service = try FXRateService(
            providers: [FXApplicationProvider(table: table, fails: true)],
            cache: cache, enabledSources: [.nbg])
        let read = try await service.read(query, asOf: day.adding(days: 5), policy: FXReadPolicy(maximumAgeDays: 4))
        #expect(read.origin == .cache)
        #expect(read.stale)
        #expect(read.missingCurrencies == ["EUR"])
        #expect(read.table.observations.first?.evidence.referenceDate == day)
        #expect(read.refreshError == .transport)
    }
    @Test func disabledSourceCannotUseCachedEvidence() async throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let table = try FXTable(source: .nbg, observations: [], retrievedAt: Date(timeIntervalSince1970: 0))
        let query = try FXQuery(source: .nbg)
        let cache = try FXMemoryCache()
        try await cache.save(table, for: query)
        let service = try FXRateService(
            providers: [FXApplicationProvider(table: table, fails: false)], cache: cache, enabledSources: [])
        await #expect(throws: FXError.sourceDisabled) {
            try await service.read(query, asOf: day, policy: FXReadPolicy())
        }
    }

    @Test func staleCurrencyIsNotHiddenByFreshCurrency() async throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let usd = FXObservation(
            source: .nbg,
            quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.6")),
            evidence: try FXEvidence(provider: "NBG", referenceDate: day, kind: .officialReference))
        let eur = FXObservation(
            source: .nbg,
            quote: try FXQuote(base: "EUR", quote: "GEL", value: ExactDecimal("2.9")),
            evidence: try FXEvidence(provider: "NBG", referenceDate: day.adding(days: -10), kind: .officialReference))
        let table = try FXTable(source: .nbg, observations: [usd, eur], retrievedAt: Date(timeIntervalSince1970: 0))
        let service = try FXRateService(
            providers: [FXApplicationProvider(table: table, fails: false)],
            cache: FXMemoryCache(), enabledSources: [.nbg])
        let read = try await service.read(
            FXQuery(source: .nbg, currencies: ["EUR", "USD"]), asOf: day,
            policy: FXReadPolicy(maximumAgeDays: 4))
        #expect(read.stale)
    }

}

struct FXBlendedFreshnessTests {
    @Test func blendedRowWithAnOldContributorMakesTheCurrencyStale() async throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 10)
        let contributor = try FXContributor(
            provider: "OLD", date: today.adding(days: -10), rate: ExactDecimal("2.6"))
        let row = FXObservation(
            source: .frankfurter, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.6")),
            evidence: try FXEvidence(
                provider: "FRANKFURTER", referenceDate: today, kind: .blendedReference,
                contributors: [contributor]))
        let table = try FXTable(
            source: .frankfurter, observations: [row], retrievedAt: Date(timeIntervalSince1970: 0))
        let service = try FXRateService(
            providers: [StaticProvider(source: .frankfurter, table: table)], cache: FXMemoryCache(),
            enabledSources: [.frankfurter])
        let read = try await service.read(
            FXQuery(source: .frankfurter, currencies: ["USD", "GEL"]), asOf: today,
            policy: FXReadPolicy(maximumAgeDays: 4))
        #expect(read.stale)
        #expect(read.staleCurrencies == ["USD", "GEL"])
    }
}
