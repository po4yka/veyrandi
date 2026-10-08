import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Coverage, staleness and availability of a read, through `FXRateService.read` with synthetic NBG tables.
struct FXReadCoverageTests {
    static func today() throws -> FinancialDate { try FinancialDate(year: 2026, month: 10, day: 10) }

    static func row(_ base: String, _ quote: String, offset: Int) throws -> FXObservation {
        FXObservation(
            source: .nbg, quote: try FXQuote(base: base, quote: quote, value: ExactDecimal("2.5")),
            evidence: try FXEvidence(
                provider: "NBG", referenceDate: try today().adding(days: offset), kind: .officialReference))
    }

    static func read(
        rows: [FXObservation], currencies: Set<String>, table: ((FXTable) throws -> FXTable)? = nil
    ) async throws -> FXRead {
        var built = try FXTable(source: .nbg, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        if let table { built = try table(built) }
        let service = try FXRateService(
            providers: [FXApplicationProvider(table: built, fails: false)], cache: FXMemoryCache(),
            enabledSources: [.nbg])
        return try await service.read(
            FXQuery(source: .nbg, currencies: currencies), asOf: today(), policy: FXReadPolicy(maximumAgeDays: 4))
    }

    @Test func staleAndMissingCurrenciesFollowTheNewestRowOfEachCurrency() async throws {
        let read = try await Self.read(
            rows: [
                Self.row("USD", "GEL", offset: 0), Self.row("USD", "GEL", offset: -9),
                Self.row("EUR", "GEL", offset: -6), Self.row("USD", "EUR", offset: -7),
            ],
            currencies: ["USD", "EUR", "GBP"])
        #expect(read.staleCurrencies == ["EUR"])
        #expect(read.missingCurrencies == ["GBP"])
        #expect(read.stale)
        #expect(read.availability == .partial)
    }

    @Test func aCurrencyOnTheQuoteSideCountsAsCovered() async throws {
        let read = try await Self.read(rows: [Self.row("USD", "GEL", offset: 0)], currencies: ["USD", "GEL"])
        #expect(read.staleCurrencies.isEmpty)
        #expect(read.missingCurrencies.isEmpty)
        #expect(read.availability == .complete)
    }

    @Test func tableThatCoversNoRequestedCurrencyIsUnavailable() async throws {
        let read = try await Self.read(
            rows: [Self.row("USD", "EUR", offset: 0)], currencies: ["RUB", "GEL"])
        #expect(read.availability == .unavailable)
        #expect(read.missingCurrencies == ["RUB", "GEL"])
    }

    @Test func tableThatCoversSomeRequestedCurrenciesIsPartial() async throws {
        let read = try await Self.read(
            rows: [Self.row("USD", "GEL", offset: 0)], currencies: ["RUB", "USD", "GEL"])
        #expect(read.availability == .partial)
        #expect(read.missingCurrencies == ["RUB"])
    }

    @Test func readTableHoldsOnlyRowsUpToTheCutoffAndKeepsItsMetadata() async throws {
        let unmapped = FXUnmappedCurrency(identifier: "XAU", reason: "metal")
        let next = Date(timeIntervalSince1970: 500)
        let read = try await Self.read(
            rows: [Self.row("USD", "GEL", offset: 0), Self.row("EUR", "GEL", offset: 1)],
            currencies: ["USD", "GEL"],
            table: {
                try FXTable(
                    source: $0.source, observations: $0.observations, retrievedAt: Date(timeIntervalSince1970: 100),
                    nextUpdateAt: next, unmapped: [unmapped])
            })
        #expect(read.table.observations.map(\.quote.base) == ["USD"])
        #expect(read.table.source == .nbg)
        #expect(read.table.retrievedAt == Date(timeIntervalSince1970: 100))
        #expect(read.table.nextUpdateAt == next)
        #expect(read.table.unmapped == [unmapped])
    }
}
