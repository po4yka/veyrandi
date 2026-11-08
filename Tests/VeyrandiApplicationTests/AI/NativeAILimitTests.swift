import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func decimal(_ text: String) -> Decimal {
    Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) ?? .nan
}

/// 2026-11-15T12:00:00Z, in November in every time zone.
private let november15 = Date(timeIntervalSince1970: 1_794_744_000)

/// A limit, the charges of this month per provider, and the held estimates, with an atomic hold as the store has.
private actor LimitStore: NativeAIPreferencesStore {
    private let limit: Decimal?
    private var spent: [NativeAIProvider: Decimal]
    private(set) var held: Decimal = 0
    private let readFails: Bool
    init(limit: Decimal?, spent: [NativeAIProvider: Decimal] = [:], readFails: Bool = false) {
        self.limit = limit; self.spent = spent; self.readFails = readFails
    }
    func read() throws -> NativeAIPreferences {
        if readFails { throw DomainValidationError.conflict }
        return .init(monthlyLimitUSD: limit)
    }
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { value }
    func catalog(for provider: NativeAIProvider) -> NativeAIModelCatalog? { nil }
    func saveCatalog(_ catalog: NativeAIModelCatalog) {}
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? {
        guard month == NativeAIUsageMonth(november15), let charge = spent[provider] else { return nil }
        var total = NativeAIUsageTotal()
        total.requests = 1; total.chargeUSD = charge
        return total
    }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {
        spent[provider, default: 0] += usage.chargeUSD ?? 0
    }
    func hold(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal) -> Bool {
        guard spent.values.reduce(0, +) + held + estimate <= limit else { return false }
        held += estimate
        return true
    }
    func release(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) { held -= estimate }
}

/// Answers with the scripted result and counts what leaves the device.
private actor ScriptedService: NativeAIService {
    private let failure: NativeAIFailure?
    private let usage: NativeAIUsage?
    private(set) var sends = 0
    init(failure: NativeAIFailure? = nil, usage: NativeAIUsage? = nil) { self.failure = failure; self.usage = usage }
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) throws -> NativeAIStructuredResponse {
        sends += 1
        if let failure { throw failure }
        return .init(json: Data("{}".utf8), returnedModel: request.model, usage: usage)
    }
    func countInputTokens(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) -> Int? { nil }
    func connect(key: String, provider: NativeAIProvider) -> NativeAIAccountFacts { .init(suffix: "1234") }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts { .init(suffix: "1234") }
    func removeKey(_ provider: NativeAIProvider) {}
    func catalog(_ provider: NativeAIProvider, at instant: Date) -> NativeAIModelCatalog {
        .init(provider: provider, models: [], fetchedAt: instant)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String) -> NativeAIAccountFacts { .init(suffix: "oaut") }
}

private let request = NativeAIStructuredRequest(
    model: "gpt-6.1-terra", instructions: "Answer.", input: "{}", schemaName: "s",
    schema: .object([.init("ok", .boolean)]))

/// At 1 USD and 5 USD per million tokens, the full output limit alone costs 0.04096 USD, so each estimate is a
/// little above 0.04 and below 0.05.
private func send(
    _ store: LimitStore, _ service: ScriptedService = ScriptedService(), model: String = "gpt-6.1-terra"
) async throws {
    let metered = NativeAIMeteredService(service, store: store, now: { november15 })
    _ = try await metered.generate(
        .init(
            model: model, instructions: request.instructions, input: request.input, schemaName: "s",
            schema: request.schema),
        provider: .openAI)
}

struct NativeAILimitTests {
    @Test func withoutALimitEverySendGoesOutAndHoldsNothing() async throws {
        let store = LimitStore(limit: nil, spent: [.openAI: decimal("99")])
        let service = ScriptedService()
        try await send(store, service)
        #expect(await service.sends == 1)
        #expect(await store.held == 0)
    }

    @Test func aSendWithinTheLimitGoesOut() async throws {
        let service = ScriptedService()
        try await send(LimitStore(limit: decimal("1.00"), spent: [.openAI: decimal("0.50")]), service)
        #expect(await service.sends == 1)
    }

    @Test func aSendWhoseEstimateGoesOverTheLimitIsRefusedBeforeItLeaves() async throws {
        let service = ScriptedService()
        await #expect(throws: NativeAIFailure.overLimit) {
            try await send(LimitStore(limit: decimal("0.54"), spent: [.openAI: decimal("0.50")]), service)
        }
        #expect(await service.sends == 0)
    }

    @Test func theChargesOfEveryProviderCountAgainstOneLimit() async throws {
        let store = LimitStore(limit: decimal("0.58"), spent: [.openAI: decimal("0.30"), .anthropic: decimal("0.25")])
        await #expect(throws: NativeAIFailure.overLimit) { try await send(store) }
    }

    @Test func aModelWithNoPriceOrAnUnreadableStoreCannotBeCheckedSoItIsRefused() async throws {
        await #expect(throws: NativeAIFailure.limitUnchecked) {
            try await send(LimitStore(limit: decimal("100")), model: "unpriced-model")
        }
        await #expect(throws: NativeAIFailure.limitUnchecked) {
            try await send(LimitStore(limit: decimal("100"), readFails: true))
        }
        try await send(LimitStore(limit: nil), model: "unpriced-model")
    }

    /// The provider can charge a request that ends truncated, refused or unanswered, so its estimate stays held.
    @Test(arguments: [NativeAIFailure.truncated, .refused, .timedOut, .invalidOutput])
    func aFailureThatMayHaveBeenChargedKeepsItsEstimate(_ failure: NativeAIFailure) async throws {
        let store = LimitStore(limit: decimal("0.06"))
        await #expect(throws: failure) { try await send(store, ScriptedService(failure: failure)) }
        #expect(await store.held > decimal("0.04"))
        await #expect(throws: NativeAIFailure.overLimit) { try await send(store) }
    }

    @Test(arguments: [NativeAIFailure.keyRejected, .rateLimited, .creditExhausted, .requestRejected])
    func aFailureWithNoChargeReleasesItsEstimate(_ failure: NativeAIFailure) async throws {
        let store = LimitStore(limit: decimal("0.06"))
        await #expect(throws: failure) { try await send(store, ScriptedService(failure: failure)) }
        #expect(await store.held == 0)
        try await send(store)
    }

    @Test func aReportedChargeReplacesTheEstimateAndAnUnknownChargeKeepsIt() async throws {
        let priced = LimitStore(limit: decimal("1"))
        try await send(priced, ScriptedService(usage: .init(inputTokens: 10, outputTokens: 10)))
        #expect(await priced.held == 0)
        let unknown = LimitStore(limit: decimal("1"))
        try await send(unknown, ScriptedService(usage: .init(inputTokens: nil, outputTokens: 10)))
        #expect(await unknown.held > decimal("0.04"))
        let unreported = LimitStore(limit: decimal("1"))
        try await send(unreported, ScriptedService(usage: nil))
        #expect(await unreported.held > decimal("0.04"))
    }

    @Test func askAIStatesBothLimitFailures() {
        #expect(NativeAnalysisFailure(rawValue: "overLimit") == .overLimit)
        #expect(NativeAnalysisFailure(rawValue: "limitUnchecked") == .limitUnchecked)
    }

    @Test(arguments: [
        ("2.50", ".", "2.5"), ("2,50", ",", "2.5"), ("10", ",", "10"), ("0.01", ".", "0.01"), (" 3 ", ".", "3"),
    ])
    func aLimitIsDollarsAndCents(_ text: String, separator: String, value: String) {
        #expect(NativeAILimit.parse(text, decimalSeparator: separator) == decimal(value))
    }

    @Test(arguments: [
        ("1.5", ","), ("1,000", "."), ("2.500", "."), ("12abc", "."), ("1e5", "."), ("0.001", "."), ("0", "."),
        ("-1", "."), ("", "."), ("1 000", ","), (".5", "."), ("5.", "."),
    ])
    func anythingElseIsNotALimit(_ text: String, separator: String) {
        #expect(NativeAILimit.parse(text, decimalSeparator: separator) == nil)
    }

    @Test(arguments: [(",", "12,5"), (".", "12.5")])
    func aStoredLimitOpensInTheSameFormat(_ separator: String, text: String) {
        #expect(NativeAILimit.text(decimal("12.50"), decimalSeparator: separator) == text)
        #expect(NativeAILimit.parse(text, decimalSeparator: separator) == decimal("12.5"))
    }
}
