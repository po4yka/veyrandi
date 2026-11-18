import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private struct StoreDown: Error {}

/// AI preferences in memory with a revision check. Each part can fail like a store that is not available, and
/// another writer can change the stored value.
private actor SessionStore: NativeAIPreferencesStore {
    enum Fault: Hashable, Sendable { case read, save, catalog, saveCatalog, usage }

    private(set) var value = NativeAIPreferences()
    private(set) var catalogs: [NativeAIProvider: NativeAIModelCatalog] = [:]
    private var totals: [String: NativeAIUsageTotal] = [:]
    private var faults: Set<Fault> = []

    func fail(_ faults: Set<Fault>) { self.faults = faults }

    /// A change by another writer, such as a second scene.
    func write(_ change: @Sendable (inout NativeAIPreferences) -> Void) throws {
        var next = value
        change(&next)
        value = next.withRevision(try value.revision.advanced())
    }

    func setTotal(_ total: NativeAIUsageTotal, provider: NativeAIProvider, month: String) {
        totals[provider.rawValue + " " + month] = total
    }

    func read() throws -> NativeAIPreferences {
        if faults.contains(.read) { throw StoreDown() }
        return value
    }
    func save(_ next: NativeAIPreferences, expectedRevision: Revision) throws -> NativeAIPreferences {
        guard !faults.contains(.save), value.revision == expectedRevision else { throw DomainValidationError.conflict }
        value = next.withRevision(try expectedRevision.advanced())
        return value
    }
    func catalog(for provider: NativeAIProvider) throws -> NativeAIModelCatalog? {
        if faults.contains(.catalog) { throw StoreDown() }
        return catalogs[provider]
    }
    func saveCatalog(_ catalog: NativeAIModelCatalog) throws {
        if faults.contains(.saveCatalog) { throw StoreDown() }
        catalogs[catalog.provider] = catalog
    }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) throws -> NativeAIUsageTotal? {
        if faults.contains(.usage) { throw StoreDown() }
        return totals[provider.rawValue + " " + month.key]
    }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
}

/// A provider service that accepts one key, lists fixed models, and can hold a key check until the test
/// releases it.
private actor SessionService: NativeAIService {
    private let models: [NativeAIProvider: [String]]
    private var catalogFailure: NativeAIFailure?
    private(set) var connected: [NativeAIProvider] = []
    private(set) var removed: [NativeAIProvider] = []
    private(set) var accountReads: [NativeAIProvider] = []
    private(set) var exchanged: [String] = []
    private var holdsConnect = false
    private var held: CheckedContinuation<Void, Never>?
    private var waiter: CheckedContinuation<Void, Never>?

    init(models: [NativeAIProvider: [String]] = [.openAI: ["gpt-6.1-terra", "gpt-6-astra"]]) { self.models = models }

    func failCatalog(_ failure: NativeAIFailure?) { catalogFailure = failure }
    func holdNextConnect() { holdsConnect = true }

    /// Returns when a key check waits for `release`.
    func waitUntilHeld() async {
        guard held == nil else { return }
        await withCheckedContinuation { waiter = $0 }
    }

    func release() {
        held?.resume()
        held = nil
    }

    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) throws -> NativeAIStructuredResponse {
        throw NativeAIFailure.serverError
    }
    func connect(key: String, provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        connected.append(provider)
        if holdsConnect {
            holdsConnect = false
            await withCheckedContinuation { continuation in
                held = continuation
                waiter?.resume()
                waiter = nil
            }
        }
        guard key == "sk-good-1234" else { throw NativeAIFailure.keyRejected }
        return .init(suffix: "1234")
    }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts {
        accountReads.append(provider)
        return .init(suffix: "1234", limitUSD: "10", remainingUSD: "2.5")
    }
    func removeKey(_ provider: NativeAIProvider) { removed.append(provider) }
    func catalog(_ provider: NativeAIProvider, at instant: Date) throws -> NativeAIModelCatalog {
        if let catalogFailure { throw catalogFailure }
        return .init(
            provider: provider, models: (models[provider] ?? []).map { .init(id: $0, displayName: $0) },
            fetchedAt: instant)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String) -> NativeAIAccountFacts {
        exchanged.append(code)
        return .init(suffix: "oaut")
    }
}

/// 2026-11-15T12:00:00Z, in November in every time zone.
private let november15 = Date(timeIntervalSince1970: 1_794_744_000)

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NativeAISettingsSessionBehaviorTests {
    private func session(
        _ service: SessionService = .init()
    ) -> (NativeAISettingsSession, SessionStore, SessionService) {
        let store = SessionStore()
        return (NativeAISettingsSession(store: store, service: service) { november15 }, store, service)
    }

    @Test func unreadableStoreIsReportedUntilAReadSucceeds() async throws {
        let (session, store, _) = session()
        try await store.write { $0.route = .off }
        await store.fail([.read])
        await session.load()
        #expect(session.storeUnavailable && session.preferences.route == .onDevice)
        await store.fail([.catalog])
        await session.load()
        #expect(session.storeUnavailable)
        await store.fail([])
        await session.load()
        #expect(!session.storeUnavailable && session.preferences.route == .off)
    }

    @Test func modelThatTheListNoLongerHasBlocksTheProvider() async throws {
        let (session, store, _) = session(.init(models: [.anthropic: ["claude-sonnet-5-5"]]))
        #expect(await session.connect(key: "sk-good-1234", provider: .anthropic))
        await session.chooseModel("claude-sonnet-5-5", for: .anthropic)
        #expect(session.blocker(.anthropic) == nil)
        try await store.saveCatalog(
            .init(
                provider: .anthropic, models: [.init(id: "claude-haiku-5-5", displayName: "Haiku")],
                fetchedAt: november15))
        await session.load()
        #expect(session.preferences.models[.anthropic] == "claude-sonnet-5-5")
        #expect(session.blocker(.anthropic) == .modelUnavailable)
        #expect(await session.use(.cloud(.anthropic)) == false)
    }

    @Test func keyWithoutAListedDefaultModelWaitsForAModelChoice() async {
        let (session, _, _) = session(.init(models: [.anthropic: ["claude-sonnet-5-5"]]))
        #expect(await session.connect(key: "sk-good-1234", provider: .anthropic))
        #expect(session.preferences.credentials[.anthropic]?.suffix == "1234")
        #expect(session.preferences.models[.anthropic] == nil)
        #expect(session.blocker(.anthropic) == .modelUnavailable)
        #expect(await session.use(.cloud(.anthropic)) == false)
        #expect(session.preferences.route == .onDevice)
        await session.chooseModel("claude-sonnet-5-5", for: .anthropic)
        #expect(session.blocker(.anthropic) == nil)
        #expect(await session.use(.cloud(.anthropic)))
        #expect(session.preferences.cloud?.model == "claude-sonnet-5-5")
    }

    @Test func replacementKeyWhoseStatusCannotBeSavedLeavesTheDevice() async {
        let (session, store, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let first = session.preferences.credentials[.openAI]
        await store.fail([.save])
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI) == false)
        // The stored status still names the earlier key, so no key may answer under it.
        #expect(session.preferences.credentials[.openAI] == first)
        #expect(await service.removed == [.openAI])
        #expect(session.accounts[.openAI] == nil)
        #expect(session.failure == .keyStoreUnavailable)
    }

    @Test func reviewChoiceIsSaved() async {
        let (session, store, _) = session()
        await session.setReviewsBeforeSending(false)
        #expect(session.preferences.reviewsBeforeSending == false)
        #expect(await store.value == session.preferences)
        #expect(session.preferences.revision != .initial)
    }

    @Test func changeAfterAConflictAppliesToTheStoredValue() async throws {
        let (session, store, _) = session()
        await session.load()
        try await store.write { $0.models[.openAI] = "gpt-6-astra" }
        await session.setReviewsBeforeSending(false)
        #expect(session.preferences.models[.openAI] == "gpt-6-astra")
        #expect(session.preferences.reviewsBeforeSending == false)
        #expect(!session.storeUnavailable)
        #expect(await store.value == session.preferences)
    }

    @Test(arguments: [false, true])
    func saveThatKeepsFailingChangesNothing(readFails: Bool) async {
        let (session, store, _) = session()
        await store.fail(readFails ? [.save, .read] : [.save])
        #expect(await session.use(.off) == false)
        #expect(session.storeUnavailable)
        #expect(session.preferences.route == .onDevice)
        #expect(await store.value.route == .onDevice)
    }

    @Test func checkedKeyThatCannotBeSavedIsReported() async {
        let (session, store, _) = session()
        await store.fail([.save])
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI) == false)
        #expect(session.failure == .keyStoreUnavailable)
        #expect(session.preferences.credentials[.openAI] == nil)
        #expect(session.busy == nil)
    }

    @Test func removedKeyWhoseStatusCannotBeSavedIsReported() async {
        let (session, store, service) = session()
        await session.connect(key: "sk-good-1234", provider: .openAI)
        await store.fail([.save])
        await session.removeKey(.openAI)
        #expect(session.failure == .keyStoreUnavailable)
        #expect(session.accounts[.openAI] == nil)
        #expect(await service.removed == [.openAI])
        #expect(session.preferences.credentials[.openAI]?.suffix == "1234")
    }

    @Test func refreshedCatalogIsSavedAndShown() async {
        let (session, store, _) = session()
        await session.refreshCatalog(.openAI)
        #expect(session.catalogs[.openAI]?.models.map(\.id) == ["gpt-6-astra", "gpt-6.1-terra"])
        #expect(session.catalogs[.openAI]?.fetchedAt == november15)
        #expect(await store.catalogs[.openAI] == session.catalogs[.openAI])
        #expect(session.failure == nil)
    }

    @Test func catalogFailuresAreReportedAndKeepNoCatalog() async {
        let (session, store, service) = session()
        await service.failCatalog(.offline)
        await session.refreshCatalog(.openAI)
        #expect(session.failure == .offline)
        await service.failCatalog(nil)
        await store.fail([.saveCatalog])
        await session.refreshCatalog(.openAI)
        #expect(session.failure == .serverError)
        #expect(session.catalogs[.openAI] == nil)
        #expect(await store.catalogs[.openAI] == nil)
    }

    @Test func usageShowsTheTotalOfTheCurrentMonthOrNothing() async {
        let (session, store, _) = session()
        var november = NativeAIUsageTotal()
        november.add(.init(inputTokens: 321, outputTokens: 40, reportedCostUSD: "0.000521"))
        var october = NativeAIUsageTotal()
        october.add(.init(inputTokens: 9_000, outputTokens: 900))
        // Keys come from the same device calendar as the session, so the test holds on any host calendar.
        let currentKey = NativeAIUsageMonth(november15).key
        let previousKey = NativeAIUsageMonth(november15.addingTimeInterval(-30 * 86_400)).key
        #expect(currentKey != previousKey)
        await store.setTotal(november, provider: .openAI, month: currentKey)
        await store.setTotal(october, provider: .openAI, month: previousKey)
        await session.refreshUsage(.openAI)
        #expect(session.totals[.openAI] == november)
        await session.refreshUsage(.anthropic)
        #expect(session.totals[.anthropic] == nil)
        await store.fail([.usage])
        await session.refreshUsage(.openAI)
        #expect(session.totals[.openAI] == nil)
    }

    @Test func accountIsReadOnlyForAStoredKey() async {
        let (session, _, service) = session()
        await session.refreshAccount(.openRouter)
        #expect(await service.accountReads.isEmpty)
        #expect(session.accounts[.openRouter] == nil)
        await session.connect(key: "sk-good-1234", provider: .openRouter)
        await session.refreshAccount(.openRouter)
        #expect(await service.accountReads == [.openRouter])
        #expect(session.accounts[.openRouter] == .init(suffix: "1234", limitUSD: "10", remainingUSD: "2.5"))
    }

    @Test func cancelledSignInAcceptsNoCallback() async throws {
        let (session, _, service) = session()
        let url = session.beginOpenRouterSignIn()
        let state = try #require(
            URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "state" }?.value)
        session.cancelOpenRouterSignIn()
        let callback = try #require(URL(string: "veyrandi://openrouter-auth?code=abc&state=\(state)"))
        #expect(await session.finishOpenRouterSignIn(callback: callback) == false)
        #expect(session.failure == .signInFailed)
        #expect(await service.exchanged.isEmpty)
        #expect(session.preferences.credentials[.openRouter] == nil)
    }

    @Test func secondProviderActionWaitsForNoneWhileOneRuns() async {
        let service = SessionService()
        let (session, _, _) = session(service)
        await service.holdNextConnect()
        let first = Task { await session.connect(key: "sk-good-1234", provider: .openAI) }
        await service.waitUntilHeld()
        #expect(session.busy == .openAI)
        #expect(await session.connect(key: "sk-good-1234", provider: .anthropic) == false)
        await service.release()
        #expect(await first.value)
        #expect(session.busy == nil)
        #expect(await service.connected == [.openAI])
        #expect(session.preferences.credentials[.openAI] != nil)
        #expect(session.preferences.credentials[.anthropic] == nil)
    }
}
