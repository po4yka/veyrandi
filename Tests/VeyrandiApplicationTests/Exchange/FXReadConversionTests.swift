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

    @Test func rangeReadConvertsAtTheRangeEndAndPerDayPricingUsesAnExplicitDate() async throws {
        let today = try Self.today()
        func usdGel(_ value: String, offset: Int) throws -> FXObservation {
            FXObservation(
                source: .nbg, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal(value)),
                evidence: try FXEvidence(
                    provider: "NBG", referenceDate: today.adding(days: offset), kind: .officialReference))
        }
        let table = try FXTable(
            source: .nbg,
            observations: [try usdGel("2.5", offset: -3), try usdGel("2.6", offset: -1), try usdGel("2.9", offset: 0)],
            retrievedAt: Date(timeIntervalSince1970: 0))
        let service = try FXRateService(
            providers: [StaticProvider(source: .nbg, table: table)], cache: FXMemoryCache(),
            enabledSources: [.nbg])
        let range = try FinancialDateRange(start: today.adding(days: -4), end: today.adding(days: -1))
        let read = try await service.read(
            FXQuery(source: .nbg, period: .range(range), currencies: ["USD", "GEL"]), asOf: today,
            policy: FXReadPolicy())
        let atEnd = try read.conversion(pair: Self.pair("USD", "GEL"), kind: .officialReference)
        #expect(atEnd.date == (try today.adding(days: -1)))
        #expect(atEnd.multiplier == ExactRational(try ExactDecimal("2.6")))
        let earlier = try FXConversion.resolve(
            table: read.table, from: "USD", to: "GEL", asOf: today.adding(days: -3), kind: .officialReference)
        #expect(earlier.multiplier == ExactRational(try ExactDecimal("2.5")))
    }

    /// `stale` and `staleCurrencies` judge each currency by its newest row. A conversion needs both legs on
    /// one date, so a pair can be unusable while no currency is stale.
    @Test func pairUsabilityFollowsTheSameDateRuleNotThePerCurrencyStaleness() async throws {
        let currencies: Set<String> = ["USD", "EUR", "GEL"]
        let split = try await Self.read(
            source: .nbg,
            rows: [
                Self.row(.nbg, "USD", "GEL", kind: .officialReference, offset: -3),
                Self.row(.nbg, "USD", "GEL", kind: .officialReference, offset: -8),
                Self.row(.nbg, "EUR", "GEL", kind: .officialReference, offset: -1),
                Self.row(.nbg, "EUR", "GEL", kind: .officialReference, offset: -8),
            ], currencies: currencies)
        #expect(!split.stale)
        #expect(split.staleCurrencies.isEmpty)
        let pair = try Self.pair("EUR", "USD")
        #expect(throws: FXError.stale) { try split.conversion(pair: pair, kind: .officialReference) }
        let allowed = try split.conversion(pair: pair, kind: .officialReference, allowsStale: true)
        #expect(try allowed.date == Self.today().adding(days: -8))

        let disjoint = try await Self.read(
            source: .nbg,
            rows: [
                Self.row(.nbg, "USD", "GEL", kind: .officialReference, offset: -3),
                Self.row(.nbg, "EUR", "GEL", kind: .officialReference, offset: -1),
            ], currencies: currencies)
        #expect(!disjoint.stale)
        #expect(throws: FXError.unavailable) { try disjoint.conversion(pair: pair, kind: .officialReference) }
    }

    @Test(arguments: [FXRateKind.bankBuy, .bankSell]) func genericReadConversionRejectsTheBankKinds(
        kind: FXRateKind
    ) async throws {
        let read = try await Self.read(
            source: .tbc, rows: [Self.row(.tbc, "USD", "GEL", kind: kind, offset: 0)], currencies: ["USD", "GEL"])
        let pair = try Self.pair("USD", "GEL")
        #expect(throws: FXError.invalidRequest) { try read.conversion(pair: pair, kind: kind) }
        #expect(throws: FXError.invalidRequest) { try read.conversion(pair: try Self.pair("GEL", "USD"), kind: kind) }
    }
}
