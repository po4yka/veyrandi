import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeCurrencySessionTests {
    @Test func failedInitialReadDoesNotInventReportingCurrencyAndRetryLoads() async {
        let store = CurrencyTestStore()
        await store.setReadFailure(true)
        let session = NativeCurrencySession(store: store, now: Date.init)
        await session.load()
        #expect(session.value == nil)
        #expect(!session.hasLoaded)
        #expect(session.failed)
        #expect(await session.chooseReportingCurrency(.eur) == false)
        await store.setReadFailure(false)
        await session.load()
        #expect(session.hasLoaded)
        #expect(session.value?.reportingCurrency == nil)
        #expect(!session.failed)
    }

    @Test func currencyAndFactPublishOnlyAfterAcceptedSave() async throws {
        let session = NativeCurrencySession(store: CurrencyTestStore(), now: Date.init)
        #expect(session.value == nil)
        #expect(await session.chooseReportingCurrency(.eur) == false)
        await session.load()
        #expect(session.value?.reportingCurrency == nil)
        #expect(await session.chooseReportingCurrency(.usd))
        #expect(session.value?.reportingCurrency == .usd)
        let fact = try NativeManualRateFact(
            basis: .manual(
                pair: .init(source: .gel, destination: .usd), rate: "0.37",
                date: FinancialDate(year: 2026, month: 10, day: 14)))
        #expect(await session.retainManualRate(fact))
        #expect(session.value?.activeRates == [fact.basis])
        #expect(session.value?.revision == Revision(2))
    }

    @Test func failedWriteKeepsAcceptedStateAndExplicitRetryCanSave() async throws {
        let store = CurrencyTestStore()
        let session = NativeCurrencySession(store: store, now: Date.init)
        await session.load()
        #expect(await session.chooseReportingCurrency(.eur))
        let accepted = session.value
        await store.setFailure(true)
        #expect(await session.chooseReportingCurrency(.usd) == false)
        #expect(session.value == accepted)
        #expect(session.failed)
        await store.setFailure(false)
        #expect(await session.chooseReportingCurrency(.usd))
        #expect(session.value?.reportingCurrency == .usd)
        #expect(!session.failed)
    }
}

@MainActor
struct NativeRateFeedSessionTests {
    private var day: FinancialDate { get throws { try FinancialDate(year: 2026, month: 10, day: 3) } }

    private func feedRate(_ code: String, _ rate: String) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: Currency(code: code), destination: .gel), rate: ExactDecimal(rate),
            provenance: .init(source: NativeRateFeed.nbg.provenance, date: try day, observedAt: Date()))
    }

    @Test func aChosenFeedAddsItsRatesAndAManualRateOfTheSameDayWins() async throws {
        let reader = FeedTestReader(rates: [try feedRate("USD", "2.6"), try feedRate("EUR", "2.86")])
        let session = NativeCurrencySession(store: CurrencyTestStore(), feeds: reader, now: Date.init)
        await session.load()
        #expect(session.value?.feed == nil, "No feed is on until the person turns one on.")
        #expect(await reader.calls == 0)
        let manual = try NativeManualRateFact(
            basis: .manual(pair: .init(source: .usd, destination: .gel), rate: "2.7", date: try day))
        #expect(await session.retainManualRate(manual))
        #expect(await session.chooseFeed(.nbg, today: try day))
        #expect(await reader.calls == 1)
        #expect(session.value?.feed == .nbg)
        #expect(session.value?.feedRates.count == 2)
        let active = try #require(session.value?.activeRates)
        #expect(active.contains(manual.basis))
        #expect(active.filter { $0.pair.source == .usd }.count == 1, "The manual USD rate of the day wins.")
        #expect(active.contains { $0.pair.source == .eur && $0.rate == (try? ExactDecimal("2.86")) })
    }

    @Test func turningTheFeedOffRemovesItsRates() async throws {
        let session = NativeCurrencySession(
            store: CurrencyTestStore(), feeds: FeedTestReader(rates: [try feedRate("USD", "2.6")]), now: Date.init)
        await session.load()
        #expect(await session.chooseFeed(.nbg, today: try day))
        #expect(await session.chooseFeed(nil, today: try day))
        #expect(session.value?.feed == nil)
        #expect(session.value?.feedRates.isEmpty == true)
        #expect(session.value?.activeRates.isEmpty == true)
    }

    @Test func aFailedRefreshKeepsTheStoredRatesAndSaysSo() async throws {
        let reader = FeedTestReader(rates: [try feedRate("USD", "2.6")])
        let session = NativeCurrencySession(store: CurrencyTestStore(), feeds: reader, now: Date.init)
        await session.load()
        #expect(await session.chooseFeed(.nbg, today: try day))
        await reader.fail()
        #expect(await session.refreshFeed(today: try day) == false)
        #expect(session.feedFailed)
        #expect(session.value?.feedRates.count == 1)
        #expect(session.value?.feedState?.checkedAt != nil, "A failed read counts for the once-a-day limit.")
    }

    @Test func aFailedFeedSaveReportsFailureAndKeepsTheStoredValue() async throws {
        let store = CurrencyTestStore()
        let session = NativeCurrencySession(store: store, feeds: FeedTestReader(rates: []), now: Date.init)
        await session.load()
        let before = session.value
        await store.setFailure(true)
        #expect(await session.chooseFeed(.nbg, today: try day) == false)
        #expect(session.failed)
        #expect(session.value == before)
    }

    @Test func aRefreshWithoutAReaderOrAFeedDoesNothing() async throws {
        let session = NativeCurrencySession(store: CurrencyTestStore(), now: Date.init)
        await session.load()
        let today = try day
        _ = await session.chooseFeed(.nbg, today: today)
        #expect(await session.refreshFeed(today: today) == false)
        #expect(session.value?.feedRates.isEmpty == true)
    }

    @Test func aFailedReadAndAFailedSaveBothReportFailure() async throws {
        let store = CurrencyTestStore()
        let reader = FeedTestReader(rates: [try feedRate("USD", "2.6")])
        let session = NativeCurrencySession(store: store, feeds: reader, now: Date.init)
        await session.load()
        #expect(await session.chooseFeed(.nbg, today: try day))
        await reader.fail()
        await store.setFailure(true)
        #expect(await session.refreshFeed(today: try day) == false)
        #expect(session.feedFailed)
        #expect(session.failed)
    }

    @Test func aFailedSaveAfterASuccessfulReadReportsFailureOnly() async throws {
        let store = CurrencyTestStore()
        let session = NativeCurrencySession(
            store: store, feeds: FeedTestReader(rates: [try feedRate("USD", "2.6")]), now: Date.init)
        await session.load()
        #expect(await session.chooseFeed(.nbg, today: try day))
        await store.setFailure(true)
        #expect(await session.refreshFeed(today: try day) == false)
        #expect(session.failed)
        #expect(!session.feedFailed)
    }

    @Test func aFailedSaveDoesNotRepeatTheDailyRequest() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let store = CurrencyTestStore()
        let reader = FeedTestReader(rates: [try feedRate("USD", "2.6")])
        let parts = calendar.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: 0))
        let today = try FinancialDate(
            year: try #require(parts.year), month: try #require(parts.month), day: try #require(parts.day))
        _ = try await store.saveFeed(NativeRateFeedState(feed: .nbg), expectedRevision: .initial)
        let session = NativeCurrencySession(store: store, feeds: reader) { Date(timeIntervalSince1970: 0) }
        await session.load()
        await store.setFailure(true)
        await session.refreshIfOld(today: today, calendar: calendar)
        await session.refreshIfOld(today: today, calendar: calendar)
        #expect(session.failed)
        #expect(await reader.calls == 1)
    }

    @Test func refreshIfOldReadsOnlyWhenTheLastCheckIsNotToday() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let reader = FeedTestReader(rates: [try feedRate("USD", "2.6")])
        let session = NativeCurrencySession(store: CurrencyTestStore(), feeds: reader, now: Date.init)
        await session.refreshIfOld(today: try day, calendar: calendar)
        #expect(await reader.calls == 0, "Nothing loaded means nothing to refresh.")
        await session.load()
        await session.refreshIfOld(today: try day, calendar: calendar)
        #expect(await reader.calls == 0, "No feed is on.")
        #expect(await session.chooseFeed(.nbg, today: try day))
        #expect(await reader.calls == 1)
        let now = calendar.dateComponents([.year, .month, .day], from: Date())
        let today = try FinancialDate(
            year: try #require(now.year), month: try #require(now.month), day: try #require(now.day))
        await session.refreshIfOld(today: today, calendar: calendar)
        #expect(await reader.calls == 1, "A check of the same day is not repeated.")
        await session.refreshIfOld(today: try day, calendar: calendar)
        #expect(await reader.calls == 2)
    }
}

private actor FeedTestReader: NativeRateFeedReader {
    private let rates: [ExchangeRateBasis]
    private var failing = false
    private(set) var calls = 0
    init(rates: [ExchangeRateBasis]) { self.rates = rates }
    func fail() { failing = true }
    func latest(_ feed: NativeRateFeed, asOf day: FinancialDate) throws -> [ExchangeRateBasis] {
        calls += 1
        if failing { throw FXError.transport }
        return rates
    }
}

private actor CurrencyTestStore: NativeCurrencyStore {
    private var value: NativeCurrencyPreferences?
    private var failure = false
    private var readFailure = false
    func setFailure(_ value: Bool) { failure = value }
    func setReadFailure(_ value: Bool) { readFailure = value }
    func read() throws -> NativeCurrencyPreferences {
        guard !readFailure else { throw DomainValidationError.invalidState("test unavailable storage") }
        return try value ?? .init()
    }
    func chooseReportingCurrency(_ currency: Currency, expectedRevision: Revision) throws -> NativeCurrencyPreferences {
        let current = try read()
        guard !failure else { throw DomainValidationError.invalidState("test unavailable storage") }
        guard current.revision == expectedRevision else { throw DomainValidationError.conflict }
        let accepted = try NativeCurrencyPreferences(
            reportingCurrency: currency, facts: current.facts, revision: expectedRevision.advanced())
        value = accepted
        return accepted
    }
    func retainManualRate(
        _ fact: NativeManualRateFact, expectedRevision: Revision
    ) throws -> NativeCurrencyPreferences {
        let current = try read()
        guard !failure else { throw DomainValidationError.invalidState("test unavailable storage") }
        guard current.revision == expectedRevision else { throw DomainValidationError.conflict }
        let accepted = try NativeCurrencyPreferences(
            reportingCurrency: current.reportingCurrency, facts: current.facts + [fact],
            revision: expectedRevision.advanced())
        value = accepted
        return accepted
    }
    func saveFeed(_ state: NativeRateFeedState?, expectedRevision: Revision) throws -> NativeCurrencyPreferences {
        let current = try read()
        guard !failure else { throw DomainValidationError.invalidState("test unavailable storage") }
        guard current.revision == expectedRevision else { throw DomainValidationError.conflict }
        let accepted = try NativeCurrencyPreferences(
            reportingCurrency: current.reportingCurrency, facts: current.facts, feedState: state,
            revision: expectedRevision.advanced())
        value = accepted
        return accepted
    }
}

struct NativeRateFeedStateTests {
    @Test func ratesOlderThanTheRetentionWindowAreDropped() throws {
        func rate(_ year: Int, _ month: Int, _ day: Int) throws -> ExchangeRateBasis {
            try ExchangeRateBasis(
                pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
                provenance: .init(
                    source: NativeRateFeed.ecb.provenance, date: FinancialDate(year: year, month: month, day: day)))
        }
        let state = try NativeRateFeedState(feed: .ecb, rates: [rate(2025, 1, 2)])
        let next = try state.adding([rate(2026, 10, 3)], at: Date())
        #expect(next.rates.map(\.provenance.date) == [try FinancialDate(year: 2026, month: 10, day: 3)])
    }
}
