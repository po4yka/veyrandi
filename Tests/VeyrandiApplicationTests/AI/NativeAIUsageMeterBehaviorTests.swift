import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func decimal(_ text: String) -> Decimal? { Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) }

private let november15 = Date(timeIntervalSince1970: 1_794_744_000)

private actor MeterStore: NativeAIPreferencesStore {
    private let catalogs: [NativeAIProvider: NativeAIModelCatalog]
    private let recordFails: Bool
    private(set) var recorded: [String] = []
    init(catalogs: [NativeAIModelCatalog] = [], recordFails: Bool = false) {
        self.catalogs = Dictionary(uniqueKeysWithValues: catalogs.map { ($0.provider, $0) })
        self.recordFails = recordFails
    }
    func read() -> NativeAIPreferences { .init() }
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { value }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) -> NativeAIModelCatalog? {
        catalogs[provider].flatMap { $0.credentialHandle == handle ? $0 : nil }
    }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog { catalog }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) throws {
        if recordFails { throw DomainValidationError.conflict }
        recorded.append("\(provider.rawValue) \(month.key) \(usage.chargeUSD.map { "\($0)" } ?? "unpriced")")
    }
}

private actor BaseService: NativeAIService {
    private let usage: NativeAIUsage?
    private(set) var calls: [String] = []
    init(usage: NativeAIUsage?) { self.usage = usage }

    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) -> NativeAIStructuredResponse {
        calls.append("generate \(provider.rawValue)")
        return .init(json: Data("{}".utf8), returnedModel: request.model, usage: usage)
    }
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async -> NativeAIStructuredResponse {
        calls.append("stream \(provider.rawValue)")
        await partial("{")
        return .init(json: Data("{}".utf8), returnedModel: request.model, usage: usage)
    }
    func countInputTokens(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) -> Int? {
        calls.append("count \(provider.rawValue)")
        return 77
    }
    func connect(key: String, provider: NativeAIProvider, handle: UUID) throws -> NativeAIAccountFacts {
        calls.append("connect \(provider.rawValue)")
        guard key == "sk-good-1234" else { throw NativeAIFailure.keyRejected }
        return .init(suffix: "1234")
    }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts {
        calls.append("account \(provider.rawValue)")
        return .init(suffix: "1234", limitUSD: "10", remainingUSD: "7.5")
    }
    func storedHandles(_ provider: NativeAIProvider) -> Set<UUID> { [] }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) { calls.append("remove \(provider.rawValue)") }
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) -> NativeAIModelCatalog {
        calls.append("catalog \(provider.rawValue)")
        return .init(
            provider: provider, models: [.init(id: "gpt-6.1-terra", displayName: "Terra")], fetchedAt: instant,
            credentialHandle: handle)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) -> NativeAIAccountFacts {
        calls.append("exchange \(code)")
        return .init(suffix: "oaut")
    }
}

private let handle = UUID()
private let request = NativeAIStructuredRequest(
    model: "gpt-6.1-terra", instructions: "", input: "", schemaName: "s", schema: .object([.init("ok", .boolean)]),
    credentialHandle: handle)

private let novemberKey = NativeAIUsageMonth(november15).key

private func utc() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return calendar
}

struct NativeAIMeteredServiceBehaviorTests {
    @Test func planUsageDoesNotCreateAnAPICharge() async throws {
        let store = MeterStore()
        let base = BaseService(usage: .init(inputTokens: 10, outputTokens: 4))
        let service = NativeAIMeteredService(base, store: store, now: Date.init)
        let result = try await service.generate(request, provider: .chatGPTPlan)
        #expect(result.usage?.inputTokens == 10)
        #expect(result.usage?.chargeUSD == nil)
        #expect(await store.recorded.isEmpty)
        #expect(NativeAIProvider.chatGPTPlan.recipients(model: request.model) == ["openai"])
    }

    @Test func answerWithoutUsageIsNotRecorded() async throws {
        let store = MeterStore()
        let service = NativeAIMeteredService(BaseService(usage: nil), store: store) { november15 }
        let response = try await service.generate(request, provider: .openAI)
        #expect(response.usage == nil && response.returnedModel == "gpt-6.1-terra")
        #expect(await store.recorded.isEmpty)
    }

    @Test func listedPricesWinOverTheTableAndTheMonthIsTheClockMonth() async throws {
        let catalog = NativeAIModelCatalog(
            provider: .openAI,
            models: [
                .init(
                    id: "gpt-6.1-terra", displayName: "Terra", promptPriceUSD: "0.000002",
                    completionPriceUSD: "0.00001")
            ],
            fetchedAt: november15, credentialHandle: handle)
        let store = MeterStore(catalogs: [catalog])
        let base = BaseService(usage: .init(inputTokens: 100, outputTokens: 10))
        let service = NativeAIMeteredService(base, store: store) { november15 }
        let response = try await service.generate(request, provider: .openAI)
        #expect(response.usage?.calculatedCostUSD == decimal("0.0003"))
        #expect(response.usage?.calculatedFrom?.source == .modelList)
        #expect(await store.recorded == ["openai \(novemberKey) 0.0003"])
    }

    @Test func reportedChargeIsKeptAndUnknownModelStaysUnpriced() async throws {
        let store = MeterStore()
        let reportedBase = BaseService(usage: .init(inputTokens: 10, outputTokens: 3, reportedCostUSD: "0.00012"))
        let reported = NativeAIMeteredService(reportedBase, store: store, now: { november15 })
        let routed = try await reported.generate(request, provider: .openRouter)
        #expect(routed.usage?.calculatedCostUSD == nil && routed.usage?.chargeUSD == decimal("0.00012"))
        let unknown = NativeAIStructuredRequest(
            model: "meta-llama/llama-5", instructions: "", input: "", schemaName: "s", schema: .boolean)
        let unpricedBase = BaseService(usage: .init(inputTokens: 10, outputTokens: 3))
        let unpriced = NativeAIMeteredService(unpricedBase, store: store, now: { november15 })
        _ = try await unpriced.generate(unknown, provider: .openRouter)
        #expect(await store.recorded == ["openrouter \(novemberKey) 0.00012", "openrouter \(novemberKey) unpriced"])
    }

    @Test func aStreamedSendIsMeteredLikeAWholeOne() async throws {
        let store = MeterStore()
        let base = BaseService(usage: .init(inputTokens: 321, outputTokens: 40))
        let service = NativeAIMeteredService(base, store: store) { november15 }
        let texts = Texts()
        let response = try await service.generate(request, provider: .openAI) { await texts.add($0) }
        #expect(await base.calls == ["stream openai"], "The stream reaches the provider.")
        #expect(await texts.items == ["{"])
        #expect(response.usage?.calculatedCostUSD == decimal("0.000521"))
        #expect(await store.recorded == ["openai \(novemberKey) 0.000521"])
    }

    @Test func failedRecordDoesNotFailThePaidAnswer() async throws {
        let store = MeterStore(recordFails: true)
        let base = BaseService(usage: .init(inputTokens: 321, outputTokens: 40))
        let service = NativeAIMeteredService(base, store: store) { november15 }
        let response = try await service.generate(request, provider: .openAI)
        #expect(response.usage?.calculatedCostUSD == decimal("0.000521"))
        #expect(await store.recorded.isEmpty)
    }

    @Test func otherCallsRecordNoUsageAndPassErrorsThrough() async throws {
        let base = BaseService(usage: nil)
        let store = MeterStore()
        let service = NativeAIMeteredService(base, store: store) { november15 }
        _ = try await service.countInputTokens(request, provider: .anthropic)
        _ = try await service.connect(key: "sk-good-1234", provider: .openAI, handle: UUID())
        await #expect(throws: NativeAIFailure.keyRejected) {
            try await service.connect(key: "sk-bad", provider: .openAI, handle: UUID())
        }
        _ = try await service.account(.openRouter)
        try await service.removeKey(.anthropic, handle: UUID())
        _ = try await service.catalog(.openAI, handle: handle, at: november15)
        _ = try await service.exchangeOpenRouterCode("code-1", verifier: "verifier-1", handle: UUID())
        #expect(await base.calls.count == 7)
        #expect(await store.recorded.isEmpty)
    }
}

struct NativeAIUsageTotalBehaviorTests {
    @Test func missingAndNegativeTokenCountsAddNothing() {
        var total = NativeAIUsageTotal()
        total.add(NativeAIUsage(inputTokens: nil, outputTokens: 5, reportedCostUSD: "0.01"))
        total.add(NativeAIUsage(inputTokens: -3, outputTokens: -1))
        total.add(NativeAIUsage(inputTokens: 7, outputTokens: nil))
        #expect(total.requests == 3)
        #expect(total.inputTokens == 7 && total.outputTokens == 5)
        #expect(total.chargeUSD == decimal("0.01") && total.unpricedRequests == 2)
    }

    @Test func monthKeyPadsTheMonthAndFollowsTheCalendarZone() throws {
        let instant = Date(timeIntervalSince1970: 1_798_759_800)
        #expect(NativeAIUsageMonth(instant, calendar: try utc()).key == "2026-12")
        var tbilisi = Calendar(identifier: .gregorian)
        tbilisi.timeZone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        let january = NativeAIUsageMonth(instant, calendar: tbilisi)
        #expect(january.key == "2027-01" && january.year == 2027 && january.month == 1)
    }
}

private actor Texts {
    private(set) var items: [String] = []
    func add(_ text: String) { items.append(text) }
}
