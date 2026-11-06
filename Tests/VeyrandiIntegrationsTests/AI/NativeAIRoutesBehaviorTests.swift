import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

/// AI choices and catalogs in memory. A read can fail like a store that is not available.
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
    func catalog(for provider: NativeAIProvider) -> NativeAIModelCatalog? { catalogs[provider] }
    func saveCatalog(_ catalog: NativeAIModelCatalog) { catalogs[catalog.provider] = catalog }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
}

/// One request that reached the cloud boundary.
private struct SentRequest: Hashable {
    let request: NativeAIStructuredRequest
    let provider: NativeAIProvider
}

/// Answers each generation with one scripted answer or failure, and records every request that it receives.
private actor RecordingService: NativeAIService {
    private let answer: Result<NativeAIStructuredResponse, NativeAIFailure>
    private let count: Result<Int?, NativeAIFailure>
    private let list: Result<[NativeAIModelDescriptor], NativeAIFailure>
    private(set) var catalogReads = 0
    private(set) var generated: [SentRequest] = []
    private(set) var counted: [SentRequest] = []

    init(
        answer: Result<NativeAIStructuredResponse, NativeAIFailure> = .failure(.serverError),
        count: Result<Int?, NativeAIFailure> = .success(nil),
        list: Result<[NativeAIModelDescriptor], NativeAIFailure> = .success([])
    ) {
        self.answer = answer; self.count = count; self.list = list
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
    func connect(key: String, provider: NativeAIProvider) throws -> NativeAIAccountFacts {
        throw NativeAIFailure.keyRejected
    }
    func account(_ provider: NativeAIProvider) throws -> NativeAIAccountFacts { throw NativeAIFailure.missingKey }
    func removeKey(_ provider: NativeAIProvider) {}
    func catalog(_ provider: NativeAIProvider, at instant: Date) throws -> NativeAIModelCatalog {
        catalogReads += 1
        return .init(provider: provider, models: try list.get(), fetchedAt: instant)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String) throws -> NativeAIAccountFacts {
        throw NativeAIFailure.signInFailed
    }
}

/// The on-device model: it is not ready, and it selects every fact into balances.
private struct OnDeviceModel: NativeAnalysisModel {
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        .unavailable(.resourcesNotReady)
    }
    func generate(_ input: NativeAnalysisModelInput) async throws -> NativeAnalysisSelection {
        .init(blocks: [.init(section: .balances, factIDs: input.facts.map(\.id))])
    }
}

private let fetchedAt = Date(timeIntervalSince1970: 1_793_000_000)

private let credential = NativeAICredentialStatus(
    handle: UUID(uuidString: "6F1C2B0E-3D4A-4C55-9E21-0A9B8C7D6E5F") ?? UUID(), suffix: "5678", origin: .pasted,
    validatedAt: fetchedAt)

private let anthropicCatalog = NativeAIModelCatalog(
    provider: .anthropic,
    models: [.init(id: "claude-haiku-5-5", displayName: "Claude Haiku 5.5", contextTokens: 200_000)],
    fetchedAt: fetchedAt)

private let openRouterCatalog = NativeAIModelCatalog(
    provider: .openRouter,
    models: [
        .init(
            id: "anthropic/claude-fable-5-1", displayName: "Claude Fable 5.1", requiresRetention: true,
            promptPriceUSD: "0.00001", completionPriceUSD: "0.00005")
    ],
    fetchedAt: fetchedAt)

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

private let facts: [NativeAnalysisFactDescriptor] = [
    .init(id: "fact-1", kind: .balance), .init(id: "fact-2", kind: .deficit),
]

private func cloudInput(
    provider: NativeAIProvider? = .anthropic, model: String = "claude-haiku-5-5"
) -> NativeAnalysisModelInput {
    .init(facts: facts, language: .english, question: .deficits, modelID: model, provider: provider)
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

    @Test func listedModelWithoutAContextHasTheSmallestContext() async {
        let value = preferences(route: .cloud(.openAI), ready: [.openAI: "gpt-6.1-terra"])
        let catalog = NativeAIModelCatalog(
            provider: .openAI, models: [.init(id: "gpt-6.1-terra", displayName: "GPT")], fetchedAt: fetchedAt)
        guard case .available(let info) = await router(value, catalogs: [catalog]).readiness(language: .english) else {
            Issue.record("A configured cloud route must be available")
            return
        }
        #expect(info.contextSize == 1)
        #expect(info.recipients == ["openai"])
    }
}

/// A chosen model that its provider no longer lists, or that no current list confirms, stops before a review.
struct NativeAIRouterModelCheckTests {
    private let chosen = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
    private let eightDaysLater = fetchedAt.addingTimeInterval(8 * 24 * 60 * 60)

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
        // The new list is saved, so the next check needs no read.
        _ = await route.readiness(language: .english)
        #expect(await service.catalogReads == 1)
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

struct NativeAIRouterGenerationTests {
    private let ready = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])

    @Test func onDeviceInputNeverReachesTheCloud() async throws {
        let service = RecordingService()
        let selection = try await router(ready, service: service).generate(cloudInput(provider: nil))
        #expect(selection.blocks == [.init(section: .balances, factIDs: ["fact-1", "fact-2"])])
        #expect(await service.generated.isEmpty)
    }

    @Test func inputReviewedForAnotherRouteIsRefusedBeforeSending() async {
        let service = RecordingService(answer: .success(response(#"{"blocks":[]}"#)))
        let routing = router(ready, service: service)
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await routing.generate(cloudInput(model: "claude-sonnet-5-5"))
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await routing.generate(cloudInput(provider: .openAI))
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await router(preferences(route: .onDevice), service: service).generate(cloudInput())
        }
        #expect(await service.generated.isEmpty)
    }

    @Test func cloudAnswerBecomesTheSelectionWithItsUsage() async throws {
        let usage = NativeAIUsage(inputTokens: 40, outputTokens: 9)
        let answer =
            #"{"blocks":[{"section":"needsReview","factIDs":["fact-2"]},{"section":"balances","factIDs":["fact-1"]}]}"#
        let service = RecordingService(answer: .success(response(answer, usage: usage)))
        let selection = try await router(ready, service: service).generate(cloudInput())
        #expect(
            selection
                == .init(
                    blocks: [
                        .init(section: .needsReview, factIDs: ["fact-2"]),
                        .init(section: .balances, factIDs: ["fact-1"]),
                    ],
                    usage: usage))
        let sent = try #require(await service.generated.first)
        #expect(sent.provider == .anthropic)
        #expect(sent.request.model == "claude-haiku-5-5" && sent.request.schemaName == "fact_selection")
        let prompt = try object(sent.request.input)
        #expect(prompt["question"] as? String == "deficits")
        let sentFacts = try #require(prompt["facts"] as? [[String: Any]])
        #expect(sentFacts.compactMap { $0["id"] as? String } == ["fact-1", "fact-2"])
        #expect(sentFacts.compactMap { $0["kind"] as? String } == ["balance", "deficit"])
        let schema = try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(sent.request.schema)) as? [String: Any])
        let block = (schema["properties"] as? [String: Any])?["blocks"] as? [String: Any]
        let section = ((block?["items"] as? [String: Any])?["properties"] as? [String: Any])?["section"]
        #expect(
            (section as? [String: Any])?["enum"] as? [String] == [
                "balances", "needsReview", "coverage", "drivers", "offsets",
            ])
    }

    @Test(arguments: [#"{"blocks":[{"section":"summary","factIDs":["fact-1"]}]}"#, #"{"sections":[]}"#, "[]"])
    func answerOutsideTheSchemaIsInvalidOutput(answer: String) async {
        let service = RecordingService(answer: .success(response(answer)))
        await #expect(throws: NativeAnalysisFailure.invalidOutput) {
            try await router(ready, service: service).generate(cloudInput())
        }
    }

    @Test(arguments: [
        (NativeAIFailure.missingKey, NativeAnalysisFailure.cloudNotConfigured),
        (.keyStoreUnavailable, .cloudNotConfigured), (.permissionDenied, .keyRejected), (.signInFailed, .keyRejected),
        (.spendLimit, .creditExhausted), (.overloaded, .rateLimited), (.timedOut, .timedOut), (.offline, .offline),
        (.refused, .refused), (.noPermittedEndpoint, .modelUnavailable), (.truncated, .invalidOutput),
        (.cancelled, .cancelled), (.routeChanged, .routeChanged), (.requestRejected, .providerFailed),
        (.serverError, .providerFailed),
    ])
    func providerFailureBecomesAnAskAIFailure(failure: NativeAIFailure, expected: NativeAnalysisFailure) async {
        let service = RecordingService(answer: .failure(failure))
        await #expect(throws: expected) { try await router(ready, service: service).generate(cloudInput()) }
        #expect(await service.generated.count == 1)
    }
}

struct NativeAIRouterPricingTests {
    @Test func listedPricesComeFromTheModelListWithItsDate() async throws {
        let pricing = try #require(
            await router(preferences(route: .off), catalogs: [openRouterCatalog]).pricing(
                model: "anthropic/claude-fable-5-1", provider: .openRouter))
        #expect(pricing.source == .modelList && pricing.listedAt == fetchedAt)
        #expect(pricing.promptUSDPerToken == Decimal(string: "0.00001", locale: Locale(identifier: "en_US_POSIX")))
        #expect(pricing.completionUSDPerToken == Decimal(string: "0.00005", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test func unlistedPricesComeFromTheTableOrAreUnknown() async throws {
        let routing = router(preferences(route: .off), catalogs: [anthropicCatalog])
        let table = try #require(await routing.pricing(model: "claude-haiku-5-5", provider: .anthropic))
        #expect(table.source == .priceTable && table.listedAt == NativeAIPriceList.listedAt)
        // 0.1 US dollars per million input tokens.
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
                    retainsData: false,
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
        #expect(route.recipient.retainsData)
        #expect(route.recipient.pricing?.source == .modelList)
        #expect(route.isDefault && route.reviewsBeforeSending)
        #expect(route.countTokens == nil)
    }

    @Test func chosenProviderThatIsNotReadyOffersTheReadyOne() async throws {
        var value = preferences(route: .cloud(.openAI), ready: [.anthropic: "claude-haiku-5-5"])
        value.credentials[.openAI] = credential
        let route = try #require(await router(value).current())
        #expect(route.recipient.provider == .anthropic && !route.isDefault)
    }

    @Test func routeCountsAndExtractsWithItsOwnProviderAndModel() async throws {
        let answer = response(#"{"passages":[\#(passage("coffee at Blue Bottle 4.50"))]}"#)
        let service = RecordingService(answer: .success(answer), count: .success(77))
        let value = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])
        let route = try #require(await router(value, service: service).current())
        let count = try #require(route.countTokens)
        #expect(try await count(captureInput()) == 77)
        let result = try await route.extractor.extract(captureInput())
        #expect(result.items.map(\.name) == ["Blue Bottle"])
        let counted = await service.counted
        let generated = await service.generated
        #expect(counted.map(\.provider) == [.anthropic] && generated.map(\.provider) == [.anthropic])
        let countRequest = try #require(counted.first?.request)
        let sendRequest = try #require(generated.first?.request)
        // The count covers the same model, instructions, and schema; the JSON key order of the input can differ.
        #expect(countRequest.model == "claude-haiku-5-5" && sendRequest.model == "claude-haiku-5-5")
        #expect(countRequest.instructions == sendRequest.instructions && countRequest.schema == sendRequest.schema)
        #expect(
            try object(countRequest.input) as NSDictionary == (try object(sendRequest.input)) as NSDictionary)
    }
}

struct CloudCaptureExtractorBehaviorTests {
    private func extractor(_ service: RecordingService) -> CloudCaptureExtractor {
        CloudCaptureExtractor(service: service, provider: .openAI, model: "gpt-6.1-terra")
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
        (.offline, .cloudTimedOut), (.keyRejected, .cloudKeyRejected), (.serverError, .cloudUnavailable),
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
    provider: NativeAIProvider? = .anthropic, model: String = "claude-haiku-5-5"
) -> NativeConversationInput {
    .init(
        question: "Why did I spend more?", language: .english,
        context: .init(thread: [], records: [], categories: []), values: [], window: nil, modelID: model,
        provider: provider)
}

struct OnDeviceAnalysisSectionTests {
    @Test(arguments: [
        (OnDeviceAnalysisSection.balances, NativeAnalysisSection.balances), (.needsReview, .needsReview),
        (.coverage, .coverage), (.drivers, .drivers), (.offsets, .offsets),
    ])
    func sectionKeepsItsMeaning(section: OnDeviceAnalysisSection, expected: NativeAnalysisSection) {
        #expect(section.value == expected)
    }
}

struct NativeAIRouterConversationTests {
    private let ready = preferences(route: .cloud(.anthropic), ready: [.anthropic: "claude-haiku-5-5"])

    @Test func cloudReplyKeepsTheSentencesAndChangesOfTheModel() async throws {
        let json =
            #"{"sentences":[{"text":"Rose to {v1}.","evidence":["v1"]}],"#
            + #""changes":[{"record":"r1","category":"k1"}]}"#
        let service = RecordingService(answer: .success(response(json)))
        let selection = try await router(ready, service: service).converse(conversationInput())
        #expect(selection.blocks.isEmpty)
        #expect(selection.reply?.sentences == [.init(text: "Rose to {v1}.", evidence: ["v1"])])
        #expect(selection.reply?.changes == [.init(record: "r1", category: "k1")])
        #expect(await service.generated.count == 1)
    }

    @Test func cloudReplyThatIsNotTheSchemaIsInvalidOutput() async {
        let service = RecordingService(answer: .success(response(#"{"blocks":[]}"#)))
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

    @Test func questionReviewedForAnotherRouteIsRefusedBeforeSending() async {
        let service = RecordingService(answer: .success(response(#"{"sentences":[],"changes":[]}"#)))
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await router(ready, service: service).converse(conversationInput(model: "claude-sonnet-5-5"))
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await router(preferences(route: .onDevice), service: service).converse(conversationInput())
        }
        #expect(await service.generated.isEmpty)
    }

    @Test func deviceQuestionStaysOnTheDeviceModel() async {
        let service = RecordingService(answer: .success(response(#"{"sentences":[],"changes":[]}"#)))
        await #expect(throws: NativeAnalysisFailure.unknownUnavailable) {
            try await router(ready, service: service).converse(conversationInput(provider: nil))
        }
        #expect(await service.generated.isEmpty)
    }
}
