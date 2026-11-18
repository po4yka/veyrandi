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

/// Answers a latest read with a table dated after the caller's day and a dated read with the table of that day.
private actor NextDayProvider: FXRateProvider {
    nonisolated let source: FXSource
    private(set) var periods: [FXPeriod] = []
    private let datedFailure: FXError?
    init(source: FXSource, datedFailure: FXError? = nil) {
        self.source = source
        self.datedFailure = datedFailure
    }

    func fetch(_ query: FXQuery) async throws -> FXTable {
        periods.append(query.period)
        if case .date = query.period, let datedFailure { throw datedFailure }
        var day = try FXLatestCutoffTests.callerDay.adding(days: 1)
        if case .date(let asked) = query.period { day = asked }
        let row = FXObservation(
            source: source, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.7")),
            evidence: try FXEvidence(provider: "P", referenceDate: day, kind: .officialReference))
        return try FXTable(
            source: source, observations: [row],
            retrievedAt: FXLatestCutoffTests.utc(try FXLatestCutoffTests.callerDay.adding(days: 1), hour: 2))
    }
}

/// A latest read of a source that publishes its own dates, for a caller whose local day is behind the bank day.
struct FXLatestInForceTests {
    @Test(arguments: [FXSource.nbg, .cbr, .ecb])
    func callerBehindTheBankDayGetsTheTableInForceOnTheCallerDay(source: FXSource) async throws {
        let provider = NextDayProvider(source: source)
        let service = try FXRateService(providers: [provider], cache: FXMemoryCache(), enabledSources: [source])
        let today = try FXLatestCutoffTests.callerDay
        let read = try await service.read(
            FXQuery(source: source, currencies: ["USD", "GEL"]), asOf: today, policy: FXReadPolicy())
        #expect(read.availability == .complete)
        #expect(read.cutoff == today)
        #expect(read.table.observations.map(\.evidence.referenceDate) == [today])
        #expect(await provider.periods == [.latest, .date(today)])
    }

    @Test func latestTableInForceOnTheCallerDayIsOneFetch() async throws {
        let today = try FXLatestCutoffTests.callerDay
        let read = try await FXLatestCutoffTests.read(source: .nbg, rowDay: today, retrievedDay: today)
        #expect(read.availability == .complete)
    }

    @Test func aFailedExtraReadKeepsTheLatestTable() async throws {
        let provider = NextDayProvider(source: .nbg, datedFailure: .http(500))
        let cache = try FXMemoryCache()
        let service = try FXRateService(providers: [provider], cache: cache, enabledSources: [.nbg])
        let query = try FXQuery(source: .nbg, currencies: ["USD", "GEL"])
        let read = try await service.read(query, asOf: FXLatestCutoffTests.callerDay, policy: FXReadPolicy())
        #expect(read.origin == .network)
        #expect(read.refreshError == nil)
        #expect(read.availability == .unavailable)
        #expect(await cache.load(query)?.observations.count == 1)
    }
}
