import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeCurrencySessionTests {
    @Test func failedInitialReadDoesNotInventReportingCurrencyAndRetryLoads() async {
        let store = CurrencyTestStore()
        await store.setReadFailure(true)
        let session = NativeCurrencySession(store: store)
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
        let session = NativeCurrencySession(store: CurrencyTestStore())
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
        let session = NativeCurrencySession(store: store)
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
}
