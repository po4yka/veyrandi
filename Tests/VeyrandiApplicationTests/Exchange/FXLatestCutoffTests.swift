import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct StaticProvider: FXRateProvider {
    let source: FXSource
    let table: FXTable
    func fetch(_ query: FXQuery) async throws -> FXTable { table }
}

/// Latest reads of sources that stamp the UTC day, for a caller whose local day is behind UTC.
struct FXLatestCutoffTests {
    static var callerDay: FinancialDate { get throws { try FinancialDate(year: 2026, month: 10, day: 4) } }

    static func utc(_ day: FinancialDate, hour: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let parts = DateComponents(year: day.year, month: day.month, day: day.day, hour: hour)
        return calendar.date(from: parts) ?? .distantPast
    }

    static func read(
        source: FXSource, variant: FXVariant = .standard, period: FXPeriod = .latest,
        rowDay: FinancialDate, retrievedDay: FinancialDate, hour: Int = 2
    ) async throws -> FXRead {
        let row = FXObservation(
            source: source, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.7")),
            evidence: try FXEvidence(provider: "P", referenceDate: rowDay, kind: .unspecified))
        let table = try FXTable(
            source: source, observations: [row], retrievedAt: utc(retrievedDay, hour: hour))
        let service = try FXRateService(
            providers: [StaticProvider(source: source, table: table)], cache: FXMemoryCache(),
            enabledSources: [source])
        let query = try FXQuery(source: source, period: period, currencies: ["USD", "GEL"], variant: variant)
        return try await service.read(query, asOf: callerDay, policy: FXReadPolicy())
    }

    @Test(arguments: [FXSource.exchangeRateOpen, .currencyAPI, .tbc])
    func rowStampedWithTheUTCDayAfterTheCallerDayIsEligible(source: FXSource) async throws {
        let next = try Self.callerDay.adding(days: 1)
        let read = try await Self.read(source: source, rowDay: next, retrievedDay: next)
        #expect(read.availability == .complete)
        #expect(read.table.observations.count == 1)
        #expect(read.origin == .network)
    }

    @Test(arguments: [FXSource.exchangeRateOpen, .currencyAPI, .tbc])
    func rowStampedTwoDaysAfterTheCallerDayStaysExcluded(source: FXSource) async throws {
        let far = try Self.callerDay.adding(days: 2)
        let read = try await Self.read(source: source, rowDay: far, retrievedDay: far)
        #expect(read.availability == .unavailable)
    }

    @Test func datedSourceRowOneDayAfterTheCallerDayStaysExcluded() async throws {
        let next = try Self.callerDay.adding(days: 1)
        let read = try await Self.read(source: .nbg, rowDay: next, retrievedDay: next)
        #expect(read.availability == .unavailable)
    }

    @Test func tbcOfficialKeepsTheCallerDay() async throws {
        let next = try Self.callerDay.adding(days: 1)
        let read = try await Self.read(source: .tbc, variant: .tbcOfficial, rowDay: next, retrievedDay: next)
        #expect(read.availability == .unavailable)
    }

    @Test func datePeriodKeepsTheCallerDay() async throws {
        let today = try Self.callerDay
        let next = try today.adding(days: 1)
        let read = try await Self.read(
            source: .currencyAPI, period: .date(today), rowDay: next, retrievedDay: next)
        #expect(read.availability == .unavailable)
    }

    @Test func oldRetrievalDateDoesNotLowerTheCutoff() async throws {
        let today = try Self.callerDay
        let read = try await Self.read(
            source: .currencyAPI, rowDay: today, retrievedDay: try today.adding(days: -3))
        #expect(read.cutoff == today)
        #expect(read.availability == .complete)
    }
}
