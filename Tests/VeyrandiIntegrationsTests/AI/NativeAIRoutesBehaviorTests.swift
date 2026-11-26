import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

private actor RoutePreferences: NativeAIPreferencesStore {
    private let value: NativeAIPreferences
    private(set) var catalogs: [NativeAIProvider: NativeAIModelCatalog]
    private let readFails: Bool
    init(_ value: NativeAIPreferences, catalogs: [NativeAIModelCatalog] = [], readFails: Bool = false) {
        self.value = value; self.readFails = readFails
        self.catalogs = Dictionary(uniqueKeysWithValues: catalogs.map { ($0.provider, $0) })
    }
    func read() throws -> NativeAIPreferences {
        if readFails { throw DomainValidationError.conflict }
        return value
    }
    func save(_ next: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { next }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) -> NativeAIModelCatalog? {
        catalogs[provider].flatMap { $0.credentialHandle == handle ? $0 : nil }
    }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog {
        catalogs[catalog.provider] = catalog
        return catalog
    }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
}

private struct SentRequest: Hashable {
    let request: NativeAIStructuredRequest
    let provider: NativeAIProvider
}

private actor RecordingService: NativeAIService {
    private let answer: Result<NativeAIStructuredResponse, NativeAIFailure>
    private let count: Result<Int?, NativeAIFailure>
    private let list: Result<[NativeAIModelDescriptor], NativeAIFailure>
    private let duringCatalogRead: @Sendable () async throws -> Void
    private(set) var catalogReads = 0
    private(set) var generated: [SentRequest] = []
    private(set) var counted: [SentRequest] = []

    init(
        answer: Result<NativeAIStructuredResponse, NativeAIFailure> = .failure(.serverError),
        count: Result<Int?, NativeAIFailure> = .success(nil),
        list: Result<[NativeAIModelDescriptor], NativeAIFailure> = .success([]),
        duringCatalogRead: @escaping @Sendable () async throws -> Void = {}
    ) {
        self.answer = answer; self.count = count; self.list = list; self.duringCatalogRead = duringCatalogRead
    }

    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) throws -> NativeAIStructuredResponse {
        generated.append(.init(request: request, provider: provider))
        return try answer.get()
    }
    func countInputTokens(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) throws -> Int? {
        counted.append(.init(request: request, provider: provider))
        return try count.get()
    }
    func connect(key: String, provider: NativeAIProvider, handle: UUID) throws -> NativeAIAccountFacts {
        throw NativeAIFailure.keyRejected
    }
    func account(_ provider: NativeAIProvider) throws -> NativeAIAccountFacts { throw NativeAIFailure.missingKey }
    func storedHandles(_ provider: NativeAIProvider) -> Set<UUID> { [] }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) {}
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws -> NativeAIModelCatalog {
        catalogReads += 1
        try await duringCatalogRead()
        return .init(provider: provider, models: try list.get(), fetchedAt: instant, credentialHandle: handle)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) throws -> NativeAIAccountFacts {
        throw NativeAIFailure.signInFailed
    }
}

private struct OnDeviceModel: NativeAnalysisModel {
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        .unavailable(.resourcesNotReady)
    }
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        throw NativeAnalysisFailure.unknownUnavailable
    }
}

private let fetchedAt = Date(timeIntervalSince1970: 1_793_000_000)

private let credential = NativeAICredentialStatus(
    handle: UUID(uuidString: "6F1C2B0E-3D4A-4C55-9E21-0A9B8C7D6E5F") ?? UUID(), suffix: "5678", origin: .pasted,
    validatedAt: fetchedAt)

private let anthropicCatalog = NativeAIModelCatalog(
    provider: .anthropic,
    models: [.init(id: "claude-haiku-5-5", displayName: "Claude Haiku 5.5", contextTokens: 200_000)],
    fetchedAt: fetchedAt, credentialHandle: credential.handle)

private let openRouterCatalog = NativeAIModelCatalog(
    provider: .openRouter,
    models: [
        .init(
            id: "anthropic/claude-fable-5-1", displayName: "Claude Fable 5.1", requiresRetention: true,
            promptPriceUSD: "0.00001", completionPriceUSD: "0.00005")
    ],
    fetchedAt: fetchedAt, credentialHandle: credential.handle)

private func preferences(
    route: NativeAIRoute, ready: [NativeAIProvider: String] = [:], reviewsBeforeSending: Bool = true
) -> NativeAIPreferences {
    .init(
        route: route, models: ready, reviewsBeforeSending: reviewsBeforeSending,
        credentials: ready.mapValues { _ in credential })
}

private func router(
    _ value: NativeAIPreferences, catalogs: [NativeAIModelCatalog] = [], service: RecordingService = .init(),
    readFails: Bool = false, now: Date = fetchedAt
) -> NativeAIRouter {
    NativeAIRouter(
        preferences: RoutePreferences(value, catalogs: catalogs, readFails: readFails), service: service,
        onDevice: OnDeviceModel(), now: { now })
}

private func response(_ json: String, usage: NativeAIUsage? = nil) -> NativeAIStructuredResponse {
    .init(json: Data(json.utf8), returnedModel: "claude-haiku-5-5", usage: usage)
}

private func object(_ text: String) throws -> [String: Any] {
    try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
}

private func captureInput(_ text: String = "coffee at Blue Bottle 4.50") throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 11, day: 3), localeIdentifier: "en_US",
        categoryNames: ["Cafe", "Travel"])
}

private func passage(_ quote: String, name: String = "Blue Bottle", category: String = "cafe") -> String {
    #"{"quote":"\#(quote)","name":"\#(name)","isIncome":false,"category":"\#(category)"}"#
}

struct NativeAIRouterReadinessTests {
    @Test func offRouteIsUnavailableAndOnDeviceRouteAsksTheDeviceModel() async {
        #expect(await router(preferences(route: .off)).readiness(language: .english) == .unavailable(.analysisOff))
        #expect(
            await router(preferences(route: .onDevice)).readiness(language: .english)
                == .unavailable(.resourcesNotReady))
    }

    @Test func unreadablePreferencesFallBackToTheOnDeviceDefault() async {
        let routing = router(
            preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"]), readFails: true)
        #expect(await routing.readiness(language: .russian) == .unavailable(.resourcesNotReady))
    }

    @Test func cloudRouteWithoutAKeyIsNotConfigured() async {
        let value = NativeAIPreferences(route: .cloud(.openAI), models: [.openAI: "gpt-6.1-terra"])
        #expect(await router(value).readiness(language: .english) == .unavailable(.cloudNotConfigured))
    }

    @Test func cloudRouteNamesTheModelKeyAndListedContext() async {
        let value = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
        let expected = NativeAnalysisModelInfo(
            modelID: "claude-haiku-5-5", contextSize: 200_000, runtime: "Anthropic API", provider: .anthropic,
            keyHandle: credential.handle, keyOrigin: .pasted)
        #expect(await router(value, catalogs: [anthropicCatalog]).readiness(language: .english) == .available(expected))
    }

    @Test func listedModelWithoutAContextHasAnUnknownContextNotASmallOne() async {
        let value = preferences(route: .cloud(.openAI), ready: [.openAI: "gpt-6.1-terra"])
        let catalog = NativeAIModelCatalog(
            provider: .openAI, models: [.init(id: "gpt-6.1-terra", displayName: "GPT")], fetchedAt: fetchedAt,
            credentialHandle: credential.handle)
        guard case .available(let info) = await router(value, catalogs: [catalog]).readiness(language: .english) else {
            Issue.record("A configured cloud route must be available")
            return
        }
        #expect(info.contextSize == nil)
        #expect(info.recipients == ["openai"])
    }
}

struct NativeAIRouterModelCheckTests {
    private let chosen = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
    private let eightDaysLater = fetchedAt.addingTimeInterval(8 * 24 * 60 * 60)

    @Test func aMonthlyLimitBlocksAnAlreadySelectedUnpricedModel() async {
        let id = "claude-future"
        var value = preferences(route: .cloud(.anthropic), ready: [.anthropic: id])
        value.monthlyLimitUSD = 1
        let catalog = NativeAIModelCatalog(
            provider: .anthropic, models: [.init(id: id, displayName: "Future")],
            fetchedAt: fetchedAt, credentialHandle: credential.handle)
        let route = router(value, catalogs: [catalog])
        #expect(await route.readiness(language: .english) == .unavailable(.limitUnchecked))
        #expect(await route.current() == nil)
    }

    @Test @MainActor func aPlanModelCanBeSelectedAndUsedWithAnAPISpendingLimit() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try SwiftDataAIPreferencesStore(storeURL: folder.appending(path: "preferences.store"))
        let handle = UUID()
        let model = NativeAIModelDescriptor(id: "plan-only", displayName: "Plan model")
        let catalog = NativeAIModelCatalog(
            provider: .chatGPTPlan, models: [model], fetchedAt: fetchedAt, credentialHandle: handle)
        let value = NativeAIPreferences(
            credentials: [.chatGPTPlan: .init(handle: handle, suffix: "", origin: .signIn, validatedAt: fetchedAt)],
            monthlyLimitUSD: 1)
        _ = try await store.save(value, expectedRevision: value.revision)
        _ = try await store.saveCatalog(catalog)
        #expect(NativeAIPriceList.pricing(provider: .chatGPTPlan, model: model.id, catalog: catalog) == nil)
        #expect(catalog.canEnforceLimit(value.monthlyLimitUSD, for: model.id))

        let service = RecordingService()
        let settings = NativeAISettingsSession(store: store, service: service) { fetchedAt }
        await settings.load()
        #expect(await settings.chooseModel(model.id, for: .chatGPTPlan))
        #expect(await settings.use(.cloud(.chatGPTPlan)))
        let router = NativeAIRouter(preferences: store, service: service, onDevice: OnDeviceModel()) { fetchedAt }
        guard case .available(let info) = await router.readiness(language: .english) else {
            Issue.record("A selected plan model must be available to Ask AI under an API spending limit")
            return
        }
        #expect(info.modelID == model.id && info.provider == .chatGPTPlan)
        #expect(await router.current() == nil)
        #expect(await service.catalogReads == 0)
    }

    @Test func retiredModelIsBlockedWithoutARead() async {
        let value = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-sonnet-5-5"])
        let service = RecordingService()
        let readiness = await router(value, catalogs: [anthropicCatalog], service: service)
            .readiness(language: .english)
        #expect(readiness == .unavailable(.modelUnavailable))
        #expect(await service.catalogReads == 0)
    }

    @Test func listThatIsOutOfDateIsReadAgainAndStillConfirmsTheModel() async {
        let service = RecordingService(list: .success(anthropicCatalog.models))
        let route = router(chosen, catalogs: [anthropicCatalog], service: service, now: eightDaysLater)
        guard case .available(let info) = await route.readiness(language: .english) else {
            Issue.record("A model that the new list confirms must be available")
            return
        }
        #expect(info.modelID == "claude-haiku-5-5" && info.contextSize == 200_000)
        _ = await route.readiness(language: .english)
        #expect(await service.catalogReads == 1)
    }

    @Test @MainActor func routingAndSettingsUseTheCatalogAcceptedDuringARefresh() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try SwiftDataAIPreferencesStore(storeURL: folder.appending(path: "prefs.sqlite"))
        _ = try await store.save(chosen, expectedRevision: .initial)
        let newest = NativeAIModelCatalog(
            provider: .anthropic, models: [], fetchedAt: fetchedAt.addingTimeInterval(1),
            credentialHandle: credential.handle)
        let service = RecordingService(list: .success(anthropicCatalog.models)) {
            _ = try await store.saveCatalog(newest)
        }
        let route = NativeAIRouter(preferences: store, service: service, onDevice: OnDeviceModel()) { fetchedAt }
        #expect(await route.readiness(language: .english) == .unavailable(.modelUnavailable))
        let session = NativeAISettingsSession(store: store, service: service) { fetchedAt }
        await session.load()
        await session.refreshCatalog(.anthropic)
        #expect(session.catalogs[.anthropic] == newest)
        #expect(session.blocker(.anthropic) == .modelUnavailable)
    }

    @Test func modelThatTheNewListDropsIsBlocked() async {
        let service = RecordingService(list: .success([.init(id: "claude-sonnet-5-5", displayName: "Sonnet")]))
        let route = router(chosen, catalogs: [anthropicCatalog], service: service, now: eightDaysLater)
        #expect(await route.readiness(language: .english) == .unavailable(.modelUnavailable))
    }

    @Test(arguments: [NativeAIFailure.offline, .timedOut, .serverError, .rateLimited])
    func listThatCannotBeReadBlocksTheOutOfDateModel(_ failure: NativeAIFailure) async {
        let route = router(
            chosen, catalogs: [anthropicCatalog], service: .init(list: .failure(failure)), now: eightDaysLater)
        #expect(await route.readiness(language: .english) == .unavailable(.modelListOutdated))
    }

    @Test func missingListThatCannotBeReadBlocksTheModel() async {
        let route = router(chosen, service: .init(list: .failure(.offline)))
        #expect(await route.readiness(language: .english) == .unavailable(.modelListOutdated))
    }

    @Test(arguments: [NativeAIFailure.keyRejected, .permissionDenied, .missingKey])
    func rejectedKeyOfTheListReadAsksForAKey(_ failure: NativeAIFailure) async {
        let route = router(
            chosen, catalogs: [anthropicCatalog], service: .init(list: .failure(failure)), now: eightDaysLater)
        #expect(await route.readiness(language: .english) == .unavailable(.keyRejected))
    }

    @Test(arguments: [
        (NativeAIFailure.cancelled, NativeAnalysisFailure.cancelled), (.keyStoreUnavailable, .cloudNotConfigured),
    ])
    func stoppedOrLockedListReadKeepsItsMeaning(_ failure: NativeAIFailure, _ reason: NativeAnalysisFailure) async {
        let route = router(chosen, service: .init(list: .failure(failure)))
        #expect(await route.readiness(language: .english) == .unavailable(reason))
    }

    @Test func offRouteAndDeviceRouteReadNoList() async {
        let service = RecordingService()
        _ = await router(preferences(route: .off), service: service).readiness(language: .english)
        _ = await router(preferences(route: .onDevice), service: service).readiness(language: .english)
        #expect(await service.catalogReads == 0)
    }
}

struct NativeAIRouterFailureTests {
    private let ready = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])

    @Test(arguments: [
        (NativeAIFailure.missingKey, NativeAnalysisFailure.routeChanged),
        (.keyStoreUnavailable, .cloudNotConfigured), (.permissionDenied, .keyRejected), (.signInFailed, .keyRejected),
        (.spendLimit, .creditExhausted), (.overloaded, .rateLimited), (.timedOut, .timedOut), (.offline, .offline),
        (.refused, .refused), (.noPermittedEndpoint, .modelUnavailable), (.truncated, .invalidOutput),
        (.cancelled, .cancelled), (.routeChanged, .answeredByAnotherModel), (.requestRejected, .providerFailed),
        (.serverError, .providerFailed),
    ])
    func providerFailureBecomesAnAskAIFailure(failure: NativeAIFailure, expected: NativeAnalysisFailure) async {
        let service = RecordingService(answer: .failure(failure))
        await #expect(throws: expected) { try await router(ready, service: service).converse(conversationInput()) }
        #expect(await service.generated.count == 1)
    }
}

struct NativeAIRouterPricingTests {
    @Test func listedPricesComeFromTheModelListWithItsDate() async throws {
        let pricing = try #require(
            await router(
                preferences(route: .off, ready: [.openRouter: "anthropic/claude-fable-5-1"]),
                catalogs: [openRouterCatalog]
            ).pricing(
                model: "anthropic/claude-fable-5-1", provider: .openRouter))
        #expect(pricing.source == .modelList && pricing.listedAt == fetchedAt)
        #expect(pricing.promptUSDPerToken == Decimal(string: "0.00001", locale: Locale(identifier: "en_US_POSIX")))
        #expect(pricing.completionUSDPerToken == Decimal(string: "0.00005", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test func unlistedPricesComeFromTheTableOrAreUnknown() async throws {
        let routing = router(preferences(route: .off), catalogs: [anthropicCatalog])
        let table = try #require(await routing.pricing(model: "claude-haiku-5-5", provider: .anthropic))
        #expect(table.source == .priceTable && table.listedAt == NativeAIPriceList.listedAt)
        #expect(table.promptUSDPerToken == Decimal(string: "0.0000001", locale: Locale(identifier: "en_US_POSIX")))
        #expect(table.longContext?.threshold == 100_000)
        #expect(await routing.pricing(model: "meta-llama/llama-5", provider: .openRouter) == nil)
    }
}

struct NativeAIRouterCaptureRouteTests {
    @Test func offRouteOffersNoCloudCapture() async {
        let value = preferences(route: .off, ready: [.anthropic: "claude-haiku-5-5"])
        #expect(await router(value).current() == nil)
    }

    @Test func providerWithoutBothKeyAndModelIsNotOffered() async {
        var value = NativeAIPreferences(route: .cloud(.openAI), models: [.anthropic: "claude-haiku-5-5"])
        value.credentials[.openAI] = credential
        #expect(await router(value).current() == nil)
    }

    @Test func firstReadyProviderIsOfferedButNotChosen() async throws {
        let value = preferences(
            route: .onDevice, ready: [.anthropic: "claude-haiku-5-5", .openRouter: "anthropic/claude-fable-5-1"],
            reviewsBeforeSending: false)
        let route = try #require(await router(value, catalogs: [anthropicCatalog]).current())
        #expect(
            route.recipient
                == .init(
                    name: "Anthropic", payer: "Anthropic", provider: .anthropic, model: "claude-haiku-5-5",
                    credential: credential, retainsData: false,
                    pricing: NativeAIPriceList.pricing(provider: .anthropic, model: "claude-haiku-5-5")))
        #expect(route.recipient.pricing?.source == .priceTable)
        #expect(!route.isDefault && !route.reviewsBeforeSending)
        #expect(route.countTokens != nil)
    }

    @Test func chosenRouterRouteKeepsItsRetentionAndHasNoCount() async throws {
        let value = preferences(
            route: .cloud(.openRouter),
            ready: [.anthropic: "claude-haiku-5-5", .openRouter: "anthropic/claude-fable-5-1"])
        let route = try #require(await router(value, catalogs: [openRouterCatalog]).current())
        #expect(route.recipient.provider == .openRouter && route.recipient.name == "OpenRouter")
        #expect(route.recipient.model == "anthropic/claude-fable-5-1")
        #expect(route.recipient.retainsData == true)
        #expect(route.recipient.pricing?.source == .modelList)
        #expect(route.isDefault && route.reviewsBeforeSending)
        #expect(route.countTokens == nil)
    }

    @Test func aModelOutsideTheModelListCannotReceiveCapture() async {
        let value = preferences(route: .cloud(.openRouter), ready: [.openRouter: "anthropic/claude-fable-5-1"])
        #expect(await router(value).current() == nil)
    }

    @Test func unavailableChosenProviderDoesNotSwitchTheRecipient() async {
        var value = preferences(route: .cloud(.openAI), ready: [.anthropic: "claude-haiku-5-5"])
        value.credentials[.openAI] = credential
        #expect(await router(value, catalogs: [anthropicCatalog]).current() == nil)
    }

    @Test(arguments: [false, true])
    func captureRechecksAnExpiredCatalogBeforeOfferingTheModel(retired: Bool) async {
        let value = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
        let service = RecordingService(list: .success(retired ? [] : anthropicCatalog.models))
        let routing = router(
            value, catalogs: [anthropicCatalog], service: service, now: fetchedAt.addingTimeInterval(8 * 86_400))
        #expect(await routing.current()?.recipient.provider == (retired ? nil : .anthropic))
        #expect(await service.catalogReads == 1)
    }

    @Test func captureRetiresWhenAnExpiredCatalogCannotBeConfirmed() async {
        let value = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
        let service = RecordingService(list: .failure(.offline))
        let routing = router(
            value, catalogs: [anthropicCatalog], service: service, now: fetchedAt.addingTimeInterval(8 * 86_400))
        #expect(await routing.current() == nil)
        #expect(await service.catalogReads == 1)
    }

    @Test func routeCountsAndExtractsWithItsOwnProviderAndModel() async throws {
        let answer = response(#"{"passages":[\#(passage("coffee at Blue Bottle 4.50"))]}"#)
        let service = RecordingService(answer: .success(answer), count: .success(77))
        let value = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
        let route = try #require(await router(value, catalogs: [anthropicCatalog], service: service).current())
        let count = try #require(route.countTokens)
        #expect(try await count(captureInput()) == 77)
        let result = try await route.extractor.extract(captureInput())
        #expect(result.items.map(\.name) == ["Blue Bottle"])
        let counted = await service.counted
        let generated = await service.generated
        #expect(counted.map(\.provider) == [.anthropic] && generated.map(\.provider) == [.anthropic])
        let countRequest = try #require(counted.first?.request)
        let sendRequest = try #require(generated.first?.request)
        #expect(countRequest.model == "claude-haiku-5-5" && sendRequest.model == "claude-haiku-5-5")
        #expect(countRequest.instructions == sendRequest.instructions && countRequest.schema == sendRequest.schema)
        #expect(
            try object(countRequest.input) as NSDictionary == (try object(sendRequest.input)) as NSDictionary)
    }
}

struct CloudCaptureExtractorBehaviorTests {
    private func extractor(_ service: RecordingService) -> CloudCaptureExtractor {
        CloudCaptureExtractor(service: service, provider: .openAI, model: "gpt-6.1-terra", credentialHandle: UUID())
    }

    @Test func proposalNamesAndCategoriesTheParserItemAndKeepsItsAmount() async throws {
        let usage = NativeAIUsage(inputTokens: 120, outputTokens: 30)
        let answer = response(#"{"passages":[\#(passage("coffee at Blue Bottle 4.50"))]}"#, usage: usage)
        let service = RecordingService(answer: .success(answer))
        let result = try await extractor(service).extract(captureInput())
        let item = try #require(result.items.first)
        #expect(result.items.count == 1)
        #expect(item.name == "Blue Bottle" && item.categoryHint == "Cafe")
        #expect(item.amount == (try ExactDecimal("4.50")))
        #expect(result.usage == usage)
        let sent = try #require(await service.generated.first)
        #expect(sent.provider == .openAI && sent.request.model == "gpt-6.1-terra")
        #expect(sent.request.schemaName == "capture_passages")
        let prompt = try object(sent.request.input)
        #expect(prompt["text"] as? String == "coffee at Blue Bottle 4.50")
        #expect(prompt["categories"] as? [String] == ["Cafe", "Travel"])
    }

    @Test func textWithoutAmountsIsNotSent() async throws {
        let service = RecordingService(answer: .success(response(#"{"passages":[]}"#)))
        let result = try await extractor(service).extract(captureInput("the parking thing"))
        #expect(result.items.isEmpty && result.notUnderstood == ["the parking thing"])
        #expect(await service.generated.isEmpty)
    }

    @Test func onlyTheFirstTwelvePassagesAreRead() async throws {
        let decoy = passage("not in the text")
        let real = passage("coffee at Blue Bottle 4.50")
        let twelfth = Array(repeating: decoy, count: 11) + [real]
        let thirteenth = Array(repeating: decoy, count: 12) + [real]
        let read = RecordingService(
            answer: .success(response(#"{"passages":[\#(twelfth.joined(separator: ","))]}"#)))
        let ignored = RecordingService(
            answer: .success(response(#"{"passages":[\#(thirteenth.joined(separator: ","))]}"#)))
        #expect(try await extractor(read).extract(captureInput()).items.map(\.name) == ["Blue Bottle"])
        let unchanged = try await extractor(ignored).extract(captureInput())
        #expect(unchanged.items.count == 1 && unchanged.items.first?.name != "Blue Bottle")
        #expect(unchanged.items.first?.categoryHint == nil)
    }

    @Test func undecodableAnswerIsReportedAsRefused() async {
        let service = RecordingService(answer: .success(response(#"{"items":[]}"#)))
        await #expect(throws: NativeCaptureFailure.cloudRefused) {
            try await extractor(service).extract(captureInput())
        }
    }

    @Test(arguments: [
        (NativeAIFailure.rateLimited, NativeCaptureFailure.cloudRateLimited), (.creditExhausted, .cloudCredit),
        (.offline, .cloudOffline), (.keyRejected, .cloudKeyRejected), (.serverError, .cloudUnavailable),
    ])
    func providerFailureAfterSendingIsReported(failure: NativeAIFailure, expected: NativeCaptureFailure) async {
        let service = RecordingService(answer: .failure(failure))
        await #expect(throws: expected) { try await extractor(service).extract(captureInput()) }
        #expect(await service.generated.count == 1)
    }

    @Test func cancelledCaptureSendsNothing() async throws {
        let service = RecordingService(answer: .success(response(#"{"passages":[]}"#)))
        let capture = extractor(service)
        let input = try captureInput()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await capture.extract(input)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await service.generated.isEmpty)
    }

    @Test func countFailureIsACaptureFailure() async throws {
        let counted = RecordingService(count: .success(64))
        #expect(try await extractor(counted).countInputTokens(captureInput()) == 64)
        let limited = RecordingService(count: .failure(.spendLimit))
        await #expect(throws: NativeCaptureFailure.cloudCredit) {
            try await extractor(limited).countInputTokens(captureInput())
        }
        #expect(await limited.counted.count == 1)
    }
}

private func conversationInput(
    provider: NativeAIProvider? = .anthropic, model: String = "claude-haiku-5-5", handle: UUID? = credential.handle
) throws -> NativeConversationInput {
    .init(
        question: "Why did I spend more?", language: .english,
        context: .init(thread: [], records: [], categories: []), values: [],
        window: try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 9, day: 24)), modelID: model,
        provider: provider, credentialHandle: provider == nil ? nil : handle)
}

struct NativeAILimitFailureTests {
    @Test func limitFailuresKeepTheirMeaningInAskAI() {
        #expect(NativeAnalysisFailure(NativeAIFailure.overLimit) == .overLimit)
        #expect(NativeAnalysisFailure(NativeAIFailure.limitUnchecked) == .limitUnchecked)
    }
}

struct NativeAIRouterConversationTests {
    private let ready = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])

    @Test func cloudReplyKeepsTheSentencesAndChangesOfTheModel() async throws {
        let json =
            #"{"sentences":[{"text":"Rose to {v1}.","evidence":["v1"]}],"#
            + #""changes":[{"record":"r1","kind":"category","category":"k1","tags":[],"account":""}]}"#
        let usage = NativeAIUsage(inputTokens: 40, outputTokens: 9)
        let service = RecordingService(answer: .success(response(json, usage: usage)))
        let selection = try await router(ready, service: service).converse(conversationInput())
        #expect(selection.reply.sentences == [.init(text: "Rose to {v1}.", evidence: ["v1"])])
        #expect(selection.reply.changes == [.init(record: "r1", category: "k1")])
        #expect(selection.usage == usage)
        let sent = try #require(await service.generated.first)
        #expect(sent.provider == .anthropic && sent.request.schemaName == "conversation_reply")
        #expect(sent.request.credentialHandle == credential.handle)
        #expect(await service.generated.count == 1)
    }

    @Test(arguments: [#"{"sections":[]}"#, "[]"])
    func cloudReplyThatIsNotTheSchemaIsInvalidOutput(answer: String) async {
        let service = RecordingService(answer: .success(response(answer)))
        await #expect(throws: NativeAnalysisFailure.invalidOutput) {
            try await router(ready, service: service).converse(conversationInput())
        }
    }

    @Test func providerFailureBecomesAnAnalysisFailure() async {
        let service = RecordingService(answer: .failure(.offline))
        await #expect(throws: NativeAnalysisFailure.offline) {
            try await router(ready, service: service).converse(conversationInput())
        }
    }

    @Test func theSentRequestHasTheSizeThatTheReviewEstimates() async throws {
        let service = RecordingService(answer: .success(response(#"{"sentences":[],"changes":[]}"#)))
        let input = try conversationInput()
        _ = try await router(ready, service: service).converse(input)
        let sent = try #require(await service.generated.first).request
        #expect(sent.estimateBytes == input.estimateBytes)
        let prompt = try input.prompt().count
        #expect(sent.estimateBytes > prompt + NativeConversationInput.instructions.utf8.count)
    }

    @Test func questionReviewedForAnotherRouteIsRefusedBeforeSending() async {
        let service = RecordingService(answer: .success(response(#"{"sentences":[],"changes":[]}"#)))
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await router(ready, service: service).converse(conversationInput(model: "claude-sonnet-5-5"))
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await router(ready, service: service).converse(conversationInput(provider: .openAI))
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await router(preferences(route: .onDevice), service: service).converse(conversationInput())
        }
        #expect(await service.generated.isEmpty)
    }

    @Test func changedCredentialRequiresAnotherReview() async {
        let service = RecordingService(answer: .failure(.missingKey))
        let subject = router(ready, service: service)
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await subject.converse(conversationInput(handle: UUID()))
        }
        #expect(await service.generated.isEmpty)
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await subject.converse(conversationInput())
        }
        #expect(await service.generated.count == 1)
    }

    @Test func deviceQuestionStaysOnTheDeviceModel() async {
        let service = RecordingService(answer: .success(response(#"{"sentences":[],"changes":[]}"#)))
        await #expect(throws: NativeAnalysisFailure.unknownUnavailable) {
            try await router(ready, service: service).converse(conversationInput(provider: nil))
        }
        #expect(await service.generated.isEmpty)
    }
}

struct NativeAIRouterReviewSwitchTests {
    @Test("Ask AI reads the review switch of Settings on each request")
    func reviewSwitch() async {
        #expect(await router(preferences(route: .onDevice)).reviewsBeforeSending())
        #expect(!(await router(preferences(route: .onDevice, reviewsBeforeSending: false)).reviewsBeforeSending()))
        #expect(await router(preferences(route: .onDevice), readFails: true).reviewsBeforeSending())
    }
}
