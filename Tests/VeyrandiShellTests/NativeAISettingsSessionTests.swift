import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private actor MemoryPreferences: NativeAIPreferencesStore {
    private var value = NativeAIPreferences()
    private var catalogs: [NativeAIProvider: NativeAIModelCatalog] = [:]
    func read() -> NativeAIPreferences { value }
    func save(_ next: NativeAIPreferences, expectedRevision: Revision) throws -> NativeAIPreferences {
        guard value.revision == expectedRevision else { throw DomainValidationError.conflict }
        value = next.withRevision(try expectedRevision.advanced())
        return value
    }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) -> NativeAIModelCatalog? {
        catalogs[provider].flatMap { $0.credentialHandle == handle ? $0 : nil }
    }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog {
        catalogs[catalog.provider] = catalog
        return catalog
    }
    private var totals: [String: NativeAIUsageTotal] = [:]
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? {
        totals[provider.rawValue + month.key]
    }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {
        totals[provider.rawValue + month.key, default: .init()].add(usage)
    }
}

private actor ScriptedService: NativeAIService, ChatGPTPlanConnecting {
    private var plan: ChatGPTPlanAccount?
    private var revocationConfirmed = true

    func restorePlan(permitsUsage: Bool, revocationConfirmed: Bool = true) -> UUID {
        let handle = UUID()
        plan = .init(handle: handle, label: "Personal plan", permitsUsage: permitsUsage)
        self.revocationConfirmed = revocationConfirmed
        return handle
    }

    func account() -> ChatGPTPlanAccount? { plan }

    func authorize(
        switchAccount: Bool, open: @escaping @MainActor @Sendable (URL) -> Void
    ) throws -> ChatGPTPlanAccount {
        guard let plan else { throw NativeAIFailure.signInFailed }
        return plan
    }

    func disconnect() -> Bool {
        plan = nil
        return revocationConfirmed
    }

    var accepts: Set<String> = ["sk-good-1234"]
    private(set) var removed: [NativeAIProvider] = []
    private(set) var exchanged: [String] = []

    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) throws -> NativeAIStructuredResponse {
        throw NativeAIFailure.serverError
    }
    func connect(key: String, provider: NativeAIProvider, handle: UUID) throws -> NativeAIAccountFacts {
        guard accepts.contains(key) else { throw NativeAIFailure.keyRejected }
        return .init(suffix: String(key.suffix(4)))
    }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts { .init(suffix: "1234") }
    func storedHandles(_ provider: NativeAIProvider) -> Set<UUID> { [] }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) { removed.append(provider) }
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) -> NativeAIModelCatalog {
        .init(
            provider: provider,
            models: ["gpt-6.1-terra", "gpt-6-astra"].map { .init(id: $0, displayName: $0) },
            fetchedAt: instant, credentialHandle: handle)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) -> NativeAIAccountFacts {
        exchanged.append(code)
        return .init(suffix: "oaut")
    }
}

@MainActor
struct NativeAISettingsSessionTests {
    private func session() -> (NativeAISettingsSession, ScriptedService) {
        let service = ScriptedService()
        return (NativeAISettingsSession(store: MemoryPreferences(), service: service, now: Date.init), service)
    }

    @Test func acceptedKeyIsStoredWithTheDefaultModelAndCanBeUsed() async {
        let (session, _) = session()
        await session.load()
        #expect(session.blocker(.openAI) == .missingKey)
        #expect(await session.use(.cloud(.openAI)) == false)
        #expect(await session.connect(key: "sk-good-1234", provider: .openAI))
        #expect(session.preferences.credentials[.openAI]?.suffix == "1234")
        #expect(session.preferences.models[.openAI] == "gpt-6.1-terra")
        #expect(await session.use(.cloud(.openAI)))
        #expect(session.preferences.cloud?.recipients == ["openai"])
    }

    @Test func reconnectingAPlanRequiresChoosingAModelForTheNewAccount() async throws {
        let (session, service) = session()
        let original = await service.restorePlan(permitsUsage: true)
        await session.connectPlan(switchAccount: false) { _ in }
        #expect(session.planAccount?.handle == original)
        #expect(session.catalogs[.chatGPTPlan]?.credentialHandle == original)
        #expect(session.preferences.models[.chatGPTPlan] == nil)
        let model = try #require(session.catalogs[.chatGPTPlan]?.models.first?.id)
        #expect(await session.chooseModel(model, for: .chatGPTPlan))
        #expect(await session.use(.cloud(.chatGPTPlan)))
        await session.openPlanSettings()
        #expect(session.preferences.route == .cloud(.chatGPTPlan))

        let replacement = await service.restorePlan(permitsUsage: true)
        await session.openPlanSettings()
        #expect(session.planAccount?.handle == replacement)
        #expect(session.preferences.credentials[.chatGPTPlan]?.handle == replacement)
        #expect(session.preferences.route == .off)
        #expect(session.preferences.models[.chatGPTPlan] == nil)
        #expect(session.catalogs[.chatGPTPlan] == nil)
    }

    @Test(arguments: [true, false])
    func disconnectClearsTheActivePlanAndReportsRevocation(confirmed: Bool) async throws {
        let (session, service) = session()
        _ = await service.restorePlan(permitsUsage: true, revocationConfirmed: confirmed)
        await session.connectPlan(switchAccount: false) { _ in }
        let model = try #require(session.catalogs[.chatGPTPlan]?.models.first?.id)
        #expect(await session.chooseModel(model, for: .chatGPTPlan))
        #expect(await session.use(.cloud(.chatGPTPlan)))
        await session.disconnectPlan()
        #expect(session.remoteRevocationUnconfirmed == !confirmed)
        #expect(session.planAccount == nil && session.catalogs[.chatGPTPlan] == nil)
        #expect(session.preferences.credentials[.chatGPTPlan] == nil && session.preferences.models[.chatGPTPlan] == nil)
        #expect(session.preferences.route == .off)

        let account = await service.restorePlan(permitsUsage: false)
        await session.connectPlan(switchAccount: true) { _ in }
        #expect(session.planAccount?.handle == account && !session.remoteRevocationUnconfirmed)
        #expect(session.preferences.credentials[.chatGPTPlan] == nil && session.catalogs[.chatGPTPlan] == nil)
        #expect(await session.use(.cloud(.chatGPTPlan)) == false)
    }

    @Test func rejectedReplacementKeepsThePreviousKey() async {
        let (session, _) = session()
        await session.connect(key: "sk-good-1234", provider: .anthropic)
        let before = session.preferences.credentials[.anthropic]
        #expect(await session.connect(key: "sk-bad-9999", provider: .anthropic) == false)
        #expect(session.failure == .keyRejected)
        #expect(session.preferences.credentials[.anthropic] == before)
    }

    @Test func removingTheActiveKeyTurnsTheRouteOff() async {
        let (session, service) = session()
        await session.connect(key: "sk-good-1234", provider: .openAI)
        await session.use(.cloud(.openAI))
        await session.removeKey(.openAI)
        #expect(session.preferences.route == .off)
        #expect(session.preferences.credentials[.openAI] == nil)
        #expect(await service.removed == [.openAI])
    }

    @Test func modelOutsideTheCatalogIsNotChosen() async {
        let (session, _) = session()
        await session.connect(key: "sk-good-1234", provider: .openAI)
        await session.chooseModel("gpt-unlisted", for: .openAI)
        #expect(session.preferences.models[.openAI] == "gpt-6.1-terra")
        await session.chooseModel("gpt-6-astra", for: .openAI)
        #expect(session.preferences.models[.openAI] == "gpt-6-astra")
    }

    @Test func signInAcceptsOnlyItsOwnCallback() async throws {
        let (session, service) = session()
        let url = session.beginOpenRouterSignIn()
        let query = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let state = try #require(query.first { $0.name == "state" }?.value)
        #expect(query.first { $0.name == "code_challenge_method" }?.value == "S256")
        #expect(query.first { $0.name == "callback_url" }?.value == "veyrandi://openrouter-auth")
        let forged = try #require(URL(string: "veyrandi://openrouter-auth?code=abc&state=other"))
        #expect(await session.finishOpenRouterSignIn(callback: forged) == false)
        #expect(session.failure == .signInFailed)
        _ = session.beginOpenRouterSignIn()
        let stale = try #require(URL(string: "veyrandi://openrouter-auth?code=abc&state=\(state)"))
        #expect(await session.finishOpenRouterSignIn(callback: stale) == false)
        let next = session.beginOpenRouterSignIn()
        let nextState = try #require(
            URLComponents(url: next, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "state" }?.value)
        let good = try #require(URL(string: "veyrandi://openrouter-auth?code=abc&state=\(nextState)"))
        #expect(await session.finishOpenRouterSignIn(callback: good))
        #expect(session.preferences.credentials[.openRouter]?.origin == .signIn)
        #expect(await service.exchanged == ["abc"])
    }
}

struct NativeOpenRouterSignInTests {
    @Test func callbackWithoutStateIsRejected() throws {
        let signIn = NativeOpenRouterSignIn()
        let missing = try #require(URL(string: "veyrandi://openrouter-auth?code=abc"))
        #expect(signIn.code(from: missing) == nil)
        let other = try #require(URL(string: "https://openrouter-auth?code=abc&state=\(signIn.state)"))
        #expect(signIn.code(from: other) == nil)
    }
}
