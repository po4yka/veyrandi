import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func decimal(_ text: String) -> Decimal {
    Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) ?? .nan
}

private let originalHandle = UUID()
private let november15 = Date(timeIntervalSince1970: 1_794_744_000)

private actor LostChargeStore: NativeAIPreferencesStore {
    private(set) var unknown: [NativeAIProvider: (requests: Int, approximate: Decimal)] = [:]
    func read() -> NativeAIPreferences { .init() }
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { value }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) -> NativeAIModelCatalog? { nil }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog { catalog }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
    func recordUnknownCharge(
        approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) {
        let current = unknown[provider] ?? (0, 0)
        unknown[provider] = (current.requests + 1, current.approximate + (approximateUSD ?? 0))
    }
}

private actor LostChargeService: NativeAIService {
    private let failure: NativeAIFailure
    private var usages: [String?]
    private(set) var reads = 0
    private(set) var checkedHandles: [UUID] = []
    private var active = originalHandle
    private let replaceKey: Bool
    init(failure: NativeAIFailure, usages: [String?], replaceKey: Bool = false) {
        self.failure = failure; self.usages = usages; self.replaceKey = replaceKey
    }
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) throws -> NativeAIStructuredResponse {
        if replaceKey { active = UUID() }
        throw failure
    }
    func countInputTokens(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) -> Int? { nil }
    func connect(key: String, provider: NativeAIProvider, handle: UUID) -> NativeAIAccountFacts {
        .init(suffix: "1234")
    }
    func account(_ provider: NativeAIProvider) -> NativeAIAccountFacts {
        reads += 1
        return .init(suffix: "1234", usageUSD: usages.isEmpty ? nil : usages.removeFirst())
    }
    func account(_ provider: NativeAIProvider, matching handle: UUID) async throws -> NativeAIAccountFacts {
        checkedHandles.append(handle)
        guard active == handle else { throw NativeAIFailure.missingKey }
        return account(provider)
    }
    func storedHandles(_ provider: NativeAIProvider) -> Set<UUID> { [] }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) {}
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) -> NativeAIModelCatalog {
        .init(provider: provider, models: [], fetchedAt: instant, credentialHandle: handle)
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) -> NativeAIAccountFacts {
        .init(suffix: "oaut")
    }
}

private func send(
    _ service: LostChargeService, _ store: LostChargeStore, provider: NativeAIProvider, handle: UUID? = originalHandle
) async {
    let metered = NativeAIMeteredService(service, store: store, now: { november15 })
    _ = try? await metered.generate(
        .init(
            model: "m", instructions: "", input: "{}", schemaName: "s", schema: .object([.init("ok", .boolean)]),
            credentialHandle: handle),
        provider: provider)
}

struct NativeAILostChargeTests {
    @Test func anOpenRouterRequestWithAnUnknownChargeRecordsTheKeyUsageChange() async {
        let service = LostChargeService(failure: .timedOut, usages: ["1.25", "1.2875"])
        let store = LostChargeStore()
        await send(service, store, provider: .openRouter)
        #expect(await service.reads == 2)
        let unknown = await store.unknown[.openRouter]
        #expect(unknown?.requests == 1)
        #expect(unknown?.approximate == decimal("0.0375"))
    }

    @Test func aReplacementWithTheSameSuffixCannotSupplyTheSecondReading() async {
        let service = LostChargeService(failure: .timedOut, usages: ["1.25", "98.00"], replaceKey: true)
        let store = LostChargeStore()
        await send(service, store, provider: .openRouter)
        #expect(await service.checkedHandles == [originalHandle, originalHandle])
        #expect(await service.reads == 1)
        #expect(await store.unknown[.openRouter]?.requests == 1)
        #expect(await store.unknown[.openRouter]?.approximate == 0)
    }

    @Test func aRequestWithoutAHandleNeverReadsTheActiveBalance() async {
        let service = LostChargeService(failure: .connectionLost, usages: ["1", "2"])
        let store = LostChargeStore()
        await send(service, store, provider: .openRouter, handle: nil)
        #expect(await service.reads == 0)
        #expect(await store.unknown[.openRouter]?.requests == 1)
        #expect(await store.unknown[.openRouter]?.approximate == 0)
    }

    @Test func aMissingOrFallingUsageRecordsNoAmount() async {
        for usages in [[nil, "1.30"], ["1.30", nil], ["1.30", "1.10"]] as [[String?]] {
            let store = LostChargeStore()
            await send(LostChargeService(failure: .connectionLost, usages: usages), store, provider: .openRouter)
            #expect(await store.unknown[.openRouter]?.requests == 1)
            #expect(await store.unknown[.openRouter]?.approximate == 0)
        }
    }

    @Test func aFailureWithNoChargeRecordsNothing() async {
        let store = LostChargeStore()
        await send(LostChargeService(failure: .keyRejected, usages: ["1", "2"]), store, provider: .openRouter)
        #expect(await store.unknown.isEmpty)
    }

    @Test(arguments: [NativeAIProvider.openAI, .anthropic])
    func otherProvidersRecordTheUnknownChargeWithoutAnExtraRequest(_ provider: NativeAIProvider) async {
        let service = LostChargeService(failure: .timedOut, usages: ["1", "2"])
        let store = LostChargeStore()
        await send(service, store, provider: provider)
        #expect(await service.reads == 0)
        #expect(await store.unknown[provider]?.requests == 1)
        #expect(await store.unknown[provider]?.approximate == 0)
    }
}
