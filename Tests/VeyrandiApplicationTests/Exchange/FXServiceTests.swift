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
        #expect(read.staleCurrencies == ["EUR"])
        #expect(read.missingCurrencies.isEmpty)
        #expect(read.availability == .complete)
    }
}

/// Reads of the NBG service with a table of one USD/GEL row per requested offset from the reference day.
struct FXServicePolicyTests {
    static var day: FinancialDate { get throws { try FinancialDate(year: 2026, month: 10, day: 10) } }

    static func row(_ value: String, offset: Int) throws -> FXObservation {
        FXObservation(
            source: .nbg, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal(value)),
            evidence: try FXEvidence(
                provider: "NBG", referenceDate: day.adding(days: offset), kind: .officialReference))
    }

    static func service(
        rows: [FXObservation], fails: Bool = false, cache: FXMemoryCache? = nil
    ) throws -> FXRateService {
        let table = try FXTable(source: .nbg, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        return try FXRateService(
            providers: [FXApplicationProvider(table: table, fails: fails)],
            cache: cache ?? FXMemoryCache(), enabledSources: [.nbg])
    }

    @Test(arguments: [(0, 0, false), (1, 0, true), (4, 4, false), (5, 4, true), (3660, 3660, false)])
    func staleOnlyWhenTheAgeExceedsTheLimit(age: Int, limit: Int, isStale: Bool) async throws {
        let service = try Self.service(rows: [Self.row("2.6", offset: -age)])
        let read = try await service.read(
            FXQuery(source: .nbg, currencies: ["USD", "GEL"]), asOf: Self.day,
            policy: FXReadPolicy(maximumAgeDays: limit))
        #expect(read.stale == isStale)
        #expect(read.staleCurrencies == (isStale ? ["USD", "GEL"] : []))
        #expect(read.availability == .complete)
    }

    @Test func dateReadIgnoresRowsAfterTheRequestedDayEvenWhenAsOfIsLater() async throws {
        let service = try Self.service(rows: [try Self.row("2.6", offset: -1), try Self.row("2.7", offset: 1)])
        let requested = try Self.day
        let read = try await service.read(
            FXQuery(source: .nbg, period: .date(requested), currencies: ["USD", "GEL"]),
            asOf: requested.adding(days: 5), policy: FXReadPolicy(maximumAgeDays: 4))
        #expect(read.cutoff == requested)
        #expect(try read.table.observations.map(\.evidence.referenceDate) == [requested.adding(days: -1)])
        #expect(!read.stale)
    }

    @Test func rangeReadIgnoresRowsAfterTheRangeEndEvenWhenAsOfIsLater() async throws {
        let service = try Self.service(rows: [try Self.row("2.6", offset: -2), try Self.row("2.7", offset: 1)])
        let start = try Self.day.adding(days: -3)
        let end = try Self.day
        let read = try await service.read(
            FXQuery(
                source: .nbg, period: .range(FinancialDateRange(start: start, end: end)),
                currencies: ["USD", "GEL"]),
            asOf: end.adding(days: 9), policy: FXReadPolicy(maximumAgeDays: 4))
        #expect(read.cutoff == end)
        #expect(try read.table.observations.map(\.evidence.referenceDate) == [end.adding(days: -2)])
    }

    @Test func disabledOfflineCacheSurfacesTheTransportErrorDespiteACachedTable() async throws {
        let cached = try FXTable(
            source: .nbg, observations: [Self.row("2.6", offset: 0)], retrievedAt: Date(timeIntervalSince1970: 0))
        let query = try FXQuery(source: .nbg, currencies: ["USD", "GEL"])
        let cache = try FXMemoryCache()
        try await cache.save(cached, for: query)
        let service = try Self.service(rows: [], fails: true, cache: cache)
        await #expect(throws: FXError.transport) {
            try await service.read(query, asOf: Self.day, policy: FXReadPolicy(allowsOfflineCache: false))
        }
        let allowed = try await service.read(query, asOf: Self.day, policy: FXReadPolicy())
        #expect(allowed.origin == .cache)
    }

    @Test(arguments: [-1, 3661]) func policyRejectsAnAgeLimitOutsideTheRange(limit: Int) {
        #expect(throws: FXError.invalidRequest) { try FXReadPolicy(maximumAgeDays: limit) }
    }

    @Test(arguments: [0, 3660]) func policyAcceptsTheBoundaryAgeLimits(limit: Int) throws {
        #expect(try FXReadPolicy(maximumAgeDays: limit).maximumAgeDays == limit)
    }

    @Test func duplicateProvidersForOneSourceAreAConflict() throws {
        let table = try FXTable(source: .nbg, observations: [], retrievedAt: Date(timeIntervalSince1970: 0))
        #expect(throws: FXError.conflict) {
            try FXRateService(
                providers: [StaticProvider(source: .nbg, table: table), StaticProvider(source: .nbg, table: table)],
                cache: FXMemoryCache(), enabledSources: [.nbg])
        }
    }

    @Test func enabledSourceWithoutAProviderIsUnsupported() async throws {
        let service = try FXRateService(providers: [], cache: FXMemoryCache(), enabledSources: [.nbg])
        await #expect(throws: FXError.unsupported) {
            try await service.read(FXQuery(source: .nbg), asOf: Self.day, policy: FXReadPolicy())
        }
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
