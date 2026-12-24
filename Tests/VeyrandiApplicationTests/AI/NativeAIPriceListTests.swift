import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func decimal(_ text: String) -> Decimal? { Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) }

struct NativeAIPriceListTests {
    @Test func tableListsCurrentModelsAndDatedSnapshotsButNotOpenRouter() throws {
        let terra = try #require(NativeAIPriceList.pricing(provider: .openAI, model: "gpt-6.1-terra"))
        #expect(terra.promptUSDPerToken == decimal("0.000001"))
        #expect(terra.completionUSDPerToken == decimal("0.000005"))
        #expect(terra.source == .priceTable)
        #expect(terra.listedAt == NativeAIPriceList.openAIListedAt)
        let snapshot = NativeAIPriceList.pricing(provider: .openAI, model: "gpt-5.4-2026-03-05")
        #expect(snapshot?.promptUSDPerToken == decimal("0.0000025"))
        #expect(NativeAIPriceList.pricing(provider: .anthropic, model: "claude-haiku-4-5-20251001") != nil)
        let mini = NativeAIPriceList.pricing(provider: .openAI, model: "gpt-5.4-mini")
        #expect(mini?.promptUSDPerToken == decimal("0.00000075"))
        #expect(NativeAIPriceList.pricing(provider: .openAI, model: "gpt-9") == nil)
        #expect(NativeAIPriceList.pricing(provider: .openRouter, model: "openai/gpt-6.1-terra") == nil)
    }

    @Test(arguments: [
        ("gpt-6.3-astra", 8, 40, 16, 60),
        ("gpt-6.2-astra", 8, 40, 16, 60),
        ("gpt-5.6-sol", 5, 30, 10, 45),
        ("gpt-6.2-sol", 2, 10, 4, 15),
    ])
    func currentOpenAIModelsUseTheCorrectTier(
        model: String, input: Int, output: Int, longInput: Int, longOutput: Int
    ) throws {
        let pricing = try #require(NativeAIPriceList.pricing(provider: .openAI, model: model))
        let million = Decimal(1_000_000)
        let standard = pricing.rates(inputTokens: 272_000)
        let long = pricing.rates(inputTokens: 272_001)
        #expect(standard.prompt * million == Decimal(input))
        #expect(standard.completion * million == Decimal(output))
        #expect(long.prompt * million == Decimal(longInput))
        #expect(long.completion * million == Decimal(longOutput))
    }

    @Test(arguments: [("claude-opus-5-6", "0.000004", "0.00002"), ("claude-sonnet-5-6", "0.000002", "0.00001")])
    func currentAnthropicModelsHaveADatedPrice(model: String, prompt: String, completion: String) throws {
        let pricing = try #require(NativeAIPriceList.pricing(provider: .anthropic, model: model))
        #expect(pricing.promptUSDPerToken == decimal(prompt) && pricing.completionUSDPerToken == decimal(completion))
        #expect(pricing.listedAt == NativeAIPriceList.anthropicListedAt)
    }

    @Test func modelListPricesComeBeforeTheTable() {
        let fetched = Date(timeIntervalSince1970: 100)
        let catalog = NativeAIModelCatalog(
            provider: .openRouter,
            models: [.init(id: "a/b", displayName: "B", promptPriceUSD: "0.000002", completionPriceUSD: "0.00001")],
            fetchedAt: fetched, credentialHandle: UUID())
        let listed = NativeAIPriceList.pricing(provider: .openRouter, model: "a/b", catalog: catalog)
        #expect(listed?.source == .modelList)
        #expect(listed?.listedAt == fetched)
        let table = NativeAIPriceList.pricing(provider: .anthropic, model: "claude-opus-5-5", catalog: nil)
        #expect(table?.source == .priceTable)
    }

    @Test func longPromptsUseTheLongContextPriceForTheWholeRequest() throws {
        let haiku = try #require(NativeAIPriceList.pricing(provider: .anthropic, model: "claude-haiku-5-5"))
        #expect(haiku.rates(inputTokens: 100_000).prompt == decimal("0.0000001"))
        #expect(haiku.rates(inputTokens: 100_001).prompt == decimal("0.0000005"))
        #expect(haiku.rates(inputTokens: 100_001).completion == decimal("0.0000025"))
    }

    @Test func reportedTokensGiveAnExactCalculatedCharge() throws {
        let terra = try #require(NativeAIPriceList.pricing(provider: .openAI, model: "gpt-6.1-terra"))
        let usage = NativeAIUsage(inputTokens: 321, outputTokens: 40).priced(terra)
        #expect(usage.calculatedCostUSD == decimal("0.000521"))
        #expect(usage.chargeUSD == decimal("0.000521"))
        #expect(usage.calculatedFrom == terra)
    }

    @Test func aReportedChargeIsNeverReplacedAndMissingTokensGiveNoCharge() throws {
        let terra = try #require(NativeAIPriceList.pricing(provider: .openAI, model: "gpt-6.1-terra"))
        let reported = NativeAIUsage(inputTokens: 321, outputTokens: 40, reportedCostUSD: "0.0002").priced(terra)
        #expect(reported.calculatedCostUSD == nil)
        #expect(reported.chargeUSD == decimal("0.0002"))
        #expect(NativeAIUsage(inputTokens: 321, outputTokens: nil).priced(terra).chargeUSD == nil)
    }

    @Test func countedInputGivesATighterBoundThanBytes() throws {
        let terra = try #require(NativeAIPriceList.pricing(provider: .openAI, model: "gpt-6.1-terra"))
        let bound = NativeAICostEstimate.maximum(inputTokens: 321, maxOutputTokens: 8_192, pricing: terra)
        #expect(bound == decimal("0.0413"))
    }

    @Test func monthlyTotalsAddChargesAndCountUnpricedRequests() throws {
        let terra = try #require(NativeAIPriceList.pricing(provider: .openAI, model: "gpt-6.1-terra"))
        var total = NativeAIUsageTotal()
        total.add(NativeAIUsage(inputTokens: 321, outputTokens: 40).priced(terra))
        total.add(NativeAIUsage(inputTokens: 321, outputTokens: 40).priced(terra))
        total.add(NativeAIUsage(inputTokens: 10, outputTokens: nil))
        #expect(total.requests == 3)
        #expect(total.inputTokens == 652)
        #expect(total.outputTokens == 80)
        #expect(total.chargeUSD == decimal("0.001042"))
        #expect(total.unpricedRequests == 1)
    }

    @Test func monthKeyUsesTheCalendar() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let instant = Date(timeIntervalSince1970: 1_797_984_000)
        #expect(NativeAIUsageMonth(instant, calendar: calendar).key == "2026-12")
    }
}

private actor UsageStore: NativeAIPreferencesStore {
    private(set) var recorded: [NativeAIUsage] = []
    func read() -> NativeAIPreferences { .init() }
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { value }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) -> NativeAIModelCatalog? { nil }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog { catalog }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {
        recorded.append(usage)
    }
}

private struct AnsweringService: NativeAIService {
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) -> NativeAIStructuredResponse {
        .init(json: Data("{}".utf8), returnedModel: request.model, usage: .init(inputTokens: 321, outputTokens: 40))
    }
    func connect(key: String, provider: NativeAIProvider, handle: UUID) -> NativeAIAccountFacts {
        .init(suffix: "1234")
    }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts { .init(suffix: "1234") }
    func storedHandles(_ provider: NativeAIProvider) -> Set<UUID> { [] }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) {}
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) -> NativeAIModelCatalog {
        .init(provider: provider, models: [], fetchedAt: instant, credentialHandle: handle)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) -> NativeAIAccountFacts {
        .init(suffix: "1234")
    }
}

struct NativeAIMeteredServiceTests {
    @Test func eachAnswerIsPricedAndRecorded() async throws {
        let store = UsageStore()
        let service = NativeAIMeteredService(AnsweringService(), store: store, now: Date.init)
        let response = try await service.generate(
            .init(
                model: "gpt-6.1-terra", instructions: "", input: "", schemaName: "s",
                schema: .object([.init("ok", .boolean)])),
            provider: .openAI)
        #expect(response.usage?.calculatedCostUSD == decimal("0.000521"))
        #expect(await store.recorded == [try #require(response.usage)])
    }
}
