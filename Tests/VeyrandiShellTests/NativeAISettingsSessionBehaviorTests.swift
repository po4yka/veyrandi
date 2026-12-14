import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private struct StoreDown: Error {}

private actor SessionStore: NativeAIPreferencesStore {
    enum Fault: Hashable, Sendable { case read, save, catalog, saveCatalog, usage }

    private(set) var value = NativeAIPreferences()
    private(set) var catalogs: [NativeAIProvider: NativeAIModelCatalog] = [:]
    private var totals: [String: NativeAIUsageTotal] = [:]
    private var faults: Set<Fault> = []

    func fail(_ faults: Set<Fault>) { self.faults = faults }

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
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) throws -> NativeAIModelCatalog? {
        if faults.contains(.catalog) { throw StoreDown() }
        return catalogs[provider].flatMap { $0.credentialHandle == handle ? $0 : nil }
    }
    func saveCatalog(_ catalog: NativeAIModelCatalog) throws -> NativeAIModelCatalog {
        if faults.contains(.saveCatalog) { throw StoreDown() }
        catalogs[catalog.provider] = catalog
        return catalog
    }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) throws -> NativeAIUsageTotal? {
        if faults.contains(.usage) { throw StoreDown() }
        return totals[provider.rawValue + " " + month.key]
    }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
}

private actor SessionService: NativeAIService {
    private var models: [NativeAIProvider: [String]]
    private var handles: [NativeAIProvider: Set<UUID>] = [:]
    private var catalogFailure: NativeAIFailure?
    private var removalFailure: UUID?
    private(set) var connected: [NativeAIProvider] = []
    private(set) var removed: [NativeAIProvider] = []
    private(set) var accountReads: [NativeAIProvider] = []
    private(set) var exchanged: [String] = []
    private var holdsConnect = false
    private var held: CheckedContinuation<Void, Never>?
    private var waiter: CheckedContinuation<Void, Never>?

    init(models: [NativeAIProvider: [String]] = [.openAI: ["gpt-6.1-terra", "gpt-6-astra"]]) { self.models = models }

    func list(_ ids: [String], for provider: NativeAIProvider) { models[provider] = ids }
    func failCatalog(_ failure: NativeAIFailure?) { catalogFailure = failure }
    func failRemoval(of handle: UUID?) { removalFailure = handle }
    func holdNextConnect() { holdsConnect = true }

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
    func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws -> NativeAIAccountFacts {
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
        handles[provider, default: []].insert(handle)
        return .init(suffix: "1234")
    }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts {
        accountReads.append(provider)
        return .init(suffix: "1234", limitUSD: "10", remainingUSD: "2.5")
    }
    func storedHandles(_ provider: NativeAIProvider) -> Set<UUID> { handles[provider, default: []] }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) throws {
        guard handle != removalFailure else { throw NativeAIFailure.keyStoreUnavailable }
        handles[provider]?.remove(handle); removed.append(provider)
    }
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) throws -> NativeAIModelCatalog {
        if let catalogFailure { throw catalogFailure }
        return .init(
            provider: provider, models: (models[provider] ?? []).map { .init(id: $0, displayName: $0) },
            fetchedAt: instant, credentialHandle: handle)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) -> NativeAIAccountFacts {
        exchanged.append(code)
        return .init(suffix: "oaut")
    }
}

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
        _ = try await store.saveCatalog(
            .init(
                provider: .anthropic, models: [.init(id: "claude-haiku-5-5", displayName: "Haiku")],
                fetchedAt: november15,
                credentialHandle: try #require(session.preferences.credentials[.anthropic]).handle))
        await session.load()
        #expect(session.preferences.models[.anthropic] == "claude-sonnet-5-5")
        #expect(session.blocker(.anthropic) == .modelUnavailable)
        #expect(await session.use(.cloud(.anthropic)) == false)
    }

    @Test func modelSelectionHonorsTheCurrentMonthlyLimit() async throws {
        let known = "claude-sonnet-5-5", unknown = "claude-future"
        let (session, store, _) = session(.init(models: [.anthropic: [known, unknown]]))
        #expect(await session.connect(key: "sk-good-1234", provider: .anthropic))
        #expect(await session.chooseModel(known, for: .anthropic))
        try await store.write { $0.monthlyLimitUSD = 1 }
        #expect(await session.chooseModel(unknown, for: .anthropic) == false)
        #expect(session.preferences.models[.anthropic] == known)
        #expect(session.blocker(.anthropic, model: unknown) == .limitUnchecked)
        #expect(session.blocker(.anthropic) == nil)
        #expect(await session.setMonthlyLimit(nil))
        #expect(await session.chooseModel(unknown, for: .anthropic))
        #expect(await session.setMonthlyLimit(1))
        #expect(session.blocker(.anthropic) == .limitUnchecked)
        #expect(await session.use(.cloud(.anthropic)) == false)
        #expect(await session.chooseModel(known, for: .anthropic))
        #expect(await session.use(.cloud(.anthropic)))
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

    @Test func failedReplacementKeepsOnlyThePreviouslyCommittedKey() async throws {
        let (session, store, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let first = try #require(session.preferences.credentials[.openAI])
        await store.fail([.save])
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI) == false)
        #expect(session.preferences.credentials[.openAI] == first)
        #expect(await service.removed == [.openAI])
        #expect(await service.storedHandles(.openAI) == [first.handle])
        #expect(session.accounts[.openAI]?.suffix == first.suffix)
        #expect(session.failure == .keyStoreUnavailable)
    }

    @Test(arguments: [false, true])
    func replacementKeyMustListTheSelectedModel(stillAvailable: Bool) async {
        let (session, _, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        await session.chooseModel("gpt-6-astra", for: .openAI)
        let original = session.preferences.credentials[.openAI]
        if !stillAvailable { await service.list(["gpt-6.1-terra"], for: .openAI) }
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        #expect(session.preferences.credentials[.openAI]?.handle != original?.handle)
        #expect(session.catalogs[.openAI]?.credentialHandle == session.preferences.credentials[.openAI]?.handle)
        #expect(session.preferences.models[.openAI] == (stillAvailable ? "gpt-6-astra" : nil))
        #expect(session.blocker(.openAI) == (stillAvailable ? nil : .modelUnavailable))
    }

    @Test func cleanupFailureAfterActivationKeepsTheNewAccountAndCanBeRetried() async throws {
        let (session, store, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        await session.chooseModel("gpt-6-astra", for: .openAI)
        #expect(await session.use(.cloud(.openAI)))
        let old = try #require(session.preferences.credentials[.openAI]?.handle)
        await service.failRemoval(of: old)
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let active = try #require(session.preferences.cloud?.credential.handle)
        #expect(active != old)
        #expect(session.preferences.cloud?.model == "gpt-6-astra")
        #expect(session.catalogs[.openAI]?.credentialHandle == active)
        #expect(session.failure == nil && session.blocker(.openAI) == nil)
        let reopened = NativeAISettingsSession(store: store, service: service, now: Date.init)
        await reopened.load()
        #expect(!reopened.storeUnavailable && reopened.blocker(.openAI) == nil)
        #expect(await service.storedHandles(.openAI) == [old, active])
        await service.failRemoval(of: nil)
        await reopened.load()
        #expect(await service.storedHandles(.openAI) == [active])
        #expect(reopened.preferences.cloud?.credential.handle == active)
    }

    @Test func loadRetiresOrphansAndPreservesTheActiveHandle() async throws {
        let (session, _, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let active = try #require(session.preferences.credentials[.openAI]?.handle)
        _ = try await service.connect(key: "sk-good-1234", provider: .openAI, handle: UUID())
        await session.load()
        #expect(await service.storedHandles(.openAI) == [active])
    }

    @Test func staleDeletionLeavesTheReplacementActive() async throws {
        let (session, store, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let stale = NativeAISettingsSession(store: store, service: service, now: Date.init)
        await stale.load()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let replacement = try #require(session.preferences.credentials[.openAI]?.handle)

        await stale.removeKey(.openAI)
        #expect(stale.failure == .routeChanged)
        #expect(await service.storedHandles(.openAI) == [replacement])
        #expect(await store.value.credentials[.openAI]?.handle == replacement)
        await session.removeKey(.openAI)
        #expect(await service.storedHandles(.openAI).isEmpty)
        #expect(await store.value.credentials[.openAI] == nil)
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
        #expect(session.accounts[.openAI]?.suffix == "1234")
        #expect(await service.removed.isEmpty)
        #expect(session.preferences.credentials[.openAI]?.suffix == "1234")
    }

    @Test func refreshedCatalogIsSavedAndShown() async {
        let (session, store, _) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        await session.refreshCatalog(.openAI)
        #expect(session.catalogs[.openAI]?.models.map(\.id) == ["gpt-6-astra", "gpt-6.1-terra"])
        #expect(session.catalogs[.openAI]?.fetchedAt == november15)
        #expect(await store.catalogs[.openAI] == session.catalogs[.openAI])
        #expect(session.failure == nil)
    }

    @Test func incompleteRefreshPreservesTheLastCompleteCatalog() async throws {
        let (session, store, service) = session()
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        let previous = try #require(session.catalogs[.openAI])
        await service.failCatalog(.incompleteCatalog)
        await session.refreshCatalog(.openAI)
        #expect(session.failure == .incompleteCatalog)
        #expect(session.catalogs[.openAI] == previous)
        #expect(await store.catalogs[.openAI] == previous)
    }

    @Test func catalogFailuresAreReportedAndKeepNoCatalog() async {
        let (session, store, service) = session()
        await service.failCatalog(.offline)
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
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

    @Test func reviewsAreSavedReplacedAndDeleted() async throws {
        let (session, store, _) = session()
        await session.load()
        let space = SpaceID()
        let weekly = try NativeAIReviewPolicy(spaceID: space, name: "Weekly review", cadence: .weekly)
        #expect(await session.saveReview(weekly))
        let renamed = try NativeAIReviewPolicy(id: weekly.id, spaceID: space, name: "Week close", cadence: .weekly)
        #expect(await session.saveReview(renamed))
        #expect(try await store.read().reviews.map(\.name) == ["Week close"])
        #expect(await session.deleteReview(weekly.id))
        #expect(try await store.read().reviews.isEmpty)
    }

    @Test func allProvidersRefreshTheirUsageAndTheMonthSumsThem() async {
        let (session, store, _) = session()
        var total = NativeAIUsageTotal()
        total.add(.init(inputTokens: 10, outputTokens: 2, reportedCostUSD: "0.25"))
        let month = NativeAIUsageMonth(november15).key
        await store.setTotal(total, provider: .openAI, month: month)
        await store.setTotal(total, provider: .anthropic, month: month)
        await session.refreshAllUsage()
        #expect(session.totals[.openAI] == total && session.totals[.anthropic] == total)
        #expect(session.monthSpentUSD == 2 * (total.chargeUSD + total.heldUSD))
    }

    @Test func aFailedOpenRouterSignInShowsTheSignInFailure() {
        let (session, _, _) = session()
        session.failOpenRouterSignIn()
        #expect(session.failure == .signInFailed)
    }
}
