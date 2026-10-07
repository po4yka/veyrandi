import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Age rule of `FXRead.conversion` and `FXRead.bankConversion`, with the default limit of four days.
struct FXReadConversionTests {
    static func today() throws -> FinancialDate { try FinancialDate(year: 2026, month: 10, day: 10) }

    static func pair(_ source: String, _ destination: String) throws -> CurrencyPair {
        CurrencyPair(source: try Currency(code: source), destination: try Currency(code: destination))
    }

    static func read(
        source: FXSource, rows: [FXObservation], currencies: Set<String>
    ) async throws -> FXRead {
        let table = try FXTable(source: source, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        let service = try FXRateService(
            providers: [StaticProvider(source: source, table: table)], cache: FXMemoryCache(),
            enabledSources: [source])
        return try await service.read(
            FXQuery(source: source, currencies: currencies), asOf: today(), policy: FXReadPolicy())
    }

    static func row(
        _ source: FXSource, _ base: String, _ quote: String, kind: FXRateKind, offset: Int,
        contributors: [FXContributor] = []
    ) throws -> FXObservation {
        FXObservation(
            source: source, quote: try FXQuote(base: base, quote: quote, value: ExactDecimal("2.5")),
            evidence: try FXEvidence(
                provider: "P", referenceDate: today().adding(days: offset), kind: kind,
                contributors: contributors))
    }

    @Test(arguments: [0, 4]) func conversionWithinTheAgeLimitSucceeds(age: Int) async throws {
        let read = try await Self.read(
            source: .nbg, rows: [Self.row(.nbg, "USD", "GEL", kind: .officialReference, offset: -age)],
            currencies: ["USD", "GEL"])
        let result = try read.conversion(pair: Self.pair("USD", "GEL"), kind: .officialReference)
        #expect(try result.date == Self.today().adding(days: -age))
    }

    @Test func conversionOneDayPastTheLimitIsStaleUnlessAllowed() async throws {
        let read = try await Self.read(
            source: .nbg, rows: [Self.row(.nbg, "USD", "GEL", kind: .officialReference, offset: -5)],
            currencies: ["USD", "GEL"])
        let pair = try Self.pair("USD", "GEL")
        #expect(throws: FXError.stale) { try read.conversion(pair: pair, kind: .officialReference) }
        let allowed = try read.conversion(pair: pair, kind: .officialReference, allowsStale: true)
        #expect(try allowed.date == Self.today().adding(days: -5))
    }

    private func bankRows(crossOffset: Int) throws -> [FXObservation] {
        [
            try Self.row(.tbc, "USD", "GEL", kind: .bankBuy, offset: crossOffset),
            try Self.row(.tbc, "EUR", "GEL", kind: .bankSell, offset: crossOffset),
            try Self.row(.tbc, "USD", "GEL", kind: .bankBuy, offset: 0),
        ]
    }

    @Test func bankCrossWithBothLegsFreshSucceeds() async throws {
        let read = try await Self.read(
            source: .tbc, rows: bankRows(crossOffset: 0).dropLast(), currencies: ["USD", "EUR", "GEL"])
        let result = try read.bankConversion(pair: Self.pair("USD", "EUR"))
        #expect(result.legs.count == 2)
    }

    @Test func bankCrossThatNeedsAnOlderDateIsStaleUnlessAllowed() async throws {
        let read = try await Self.read(
            source: .tbc, rows: bankRows(crossOffset: -6), currencies: ["USD", "EUR", "GEL"])
        let pair = try Self.pair("USD", "EUR")
        #expect(throws: FXError.stale) { try read.bankConversion(pair: pair) }
        let allowed = try read.bankConversion(pair: pair, allowsStale: true)
        #expect(try allowed.date == Self.today().adding(days: -6))
    }

    @Test func blendedRowWithAnOldContributorIsStale() async throws {
        let old = try FXContributor(
            provider: "OLD", date: Self.today().adding(days: -10), rate: ExactDecimal("2.5"))
        let read = try await Self.read(
            source: .frankfurter,
            rows: [Self.row(.frankfurter, "USD", "GEL", kind: .blendedReference, offset: 0, contributors: [old])],
            currencies: ["USD", "GEL"])
        let pair = try Self.pair("USD", "GEL")
        #expect(throws: FXError.stale) { try read.conversion(pair: pair, kind: .blendedReference) }
        let allowed = try read.conversion(pair: pair, kind: .blendedReference, allowsStale: true)
        #expect(try allowed.freshnessDate == Self.today().adding(days: -10))
    }
}
