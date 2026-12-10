import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct StoreFailures: Sendable {
    var catalog = false
    var hold = false
    var release = false
    var unknown = false
}

private actor FailingStore: NativeAIPreferencesStore {
    private let failures: StoreFailures
    private let limit: Decimal?
    private(set) var releases = 0
    private(set) var unknowns: [Decimal?] = []
    init(_ failures: StoreFailures = .init(), limit: Decimal? = 5) { self.failures = failures; self.limit = limit }
    func read() -> NativeAIPreferences { .init(monthlyLimitUSD: limit) }
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { value }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) throws -> NativeAIModelCatalog? {
        if failures.catalog { throw DomainValidationError.conflict }
        return nil
    }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog { catalog }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
    func hold(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal) throws
        -> Bool
    {
        if failures.hold { throw DomainValidationError.conflict }
        return true
    }
    func release(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) throws {
        releases += 1
        if failures.release { throw DomainValidationError.conflict }
    }
    func recordUnknownCharge(approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth) throws {
        unknowns.append(approximateUSD)
        if failures.unknown { throw DomainValidationError.conflict }
    }
}

private actor PlainStore: NativeAIPreferencesStore {
    func read() -> NativeAIPreferences { .init(monthlyLimitUSD: 5) }
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) -> NativeAIPreferences { value }
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) -> NativeAIModelCatalog? { nil }
    func saveCatalog(_ catalog: NativeAIModelCatalog) -> NativeAIModelCatalog { catalog }
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) -> NativeAIUsageTotal? { nil }
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) {}
}

private struct ScriptedService: NativeAIService {
    let failure: NativeAIFailure?
    let handles: Set<UUID>
    init(failure: NativeAIFailure? = nil, handles: Set<UUID> = []) { self.failure = failure; self.handles = handles }
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse {
        if let failure { throw failure }
        return .init(
            json: Data("{}".utf8), returnedModel: request.model, usage: .init(inputTokens: 10, outputTokens: 3))
    }
    func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws -> NativeAIAccountFacts {
        .init(suffix: "1234")
    }
    func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts { throw NativeAIFailure.offline }
    func storedHandles(_ provider: NativeAIProvider) async throws -> Set<UUID> { handles }
    func removeKey(_ provider: NativeAIProvider, handle: UUID) async throws {}
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws -> NativeAIModelCatalog {
        throw NativeAIFailure.incompleteCatalog
    }
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) async throws -> NativeAIAccountFacts {
        .init(suffix: "oaut")
    }
}

struct NativeAIUsageMeterFailureTests {
    private let request = NativeAIStructuredRequest(
        model: "gpt-6.1-terra", instructions: "", input: "", schemaName: "s", schema: .object([.init("ok", .boolean)]))
    private let instant = Date(timeIntervalSince1970: 1_794_744_000)

    @Test func anUnreadablePriceCatalogStillLetsTheAnswerThrough() async throws {
        let store = FailingStore(.init(catalog: true))
        let service = NativeAIMeteredService(ScriptedService(), store: store) { instant }
        let response = try await service.generate(request, provider: .openAI)
        #expect(response.returnedModel == "gpt-6.1-terra")
        #expect(response.usage?.inputTokens == 10)
        #expect(response.usage?.chargeUSD != nil)
    }

    @Test func aFailedHoldRefusesTheSendAsAnUncheckedLimit() async throws {
        let service = NativeAIMeteredService(ScriptedService(), store: FailingStore(.init(hold: true))) { instant }
        await #expect(throws: NativeAIFailure.limitUnchecked) { try await service.generate(request, provider: .openAI) }
    }

    @Test func aFailedReleaseDoesNotHideTheProviderRefusal() async throws {
        let store = FailingStore(.init(release: true))
        let service = NativeAIMeteredService(ScriptedService(failure: .keyRejected), store: store) { instant }
        await #expect(throws: NativeAIFailure.keyRejected) { try await service.generate(request, provider: .openAI) }
        #expect(await store.releases == 1)
    }

    @Test func cancellationBeforeASendReleasesTheReservation() async {
        let store = FailingStore()
        let service = NativeAIMeteredService(ScriptedService(failure: .cancelledBeforeSend), store: store) { instant }
        await #expect(throws: NativeAIFailure.cancelledBeforeSend) {
            try await service.generate(request, provider: .openAI)
        }
        #expect(await store.releases == 1)
        #expect(await store.unknowns.isEmpty)
    }

    @Test func cancellationAfterASendRetainsTheUnknownCharge() async {
        let store = FailingStore()
        let service = NativeAIMeteredService(ScriptedService(failure: .cancelled), store: store) { instant }
        await #expect(throws: NativeAIFailure.cancelled) { try await service.generate(request, provider: .openAI) }
        #expect(await store.releases == 0)
        #expect(await store.unknowns == [nil])
    }

    @Test func aStoreWithoutHoldingStillCompletesAPricedSend() async throws {
        let service = NativeAIMeteredService(ScriptedService(), store: PlainStore()) { instant }
        let response = try await service.generate(request, provider: .openAI)
        #expect(response.usage?.chargeUSD != nil)
    }

    @Test func aTimeoutRecordsAnUnknownChargeEvenWhenTheKeyBalanceIsUnreadable() async throws {
        let store = FailingStore(.init(unknown: true), limit: nil)
        let service = NativeAIMeteredService(ScriptedService(failure: .timedOut), store: store) { instant }
        await #expect(throws: NativeAIFailure.timedOut) { try await service.generate(request, provider: .openRouter) }
        #expect(await store.unknowns == [nil])
    }

    @Test func storedHandlesComeFromTheWrappedService() async throws {
        let handle = UUID()
        let service = NativeAIMeteredService(ScriptedService(handles: [handle]), store: PlainStore(), now: Date.init)
        #expect(try await service.storedHandles(.openAI) == [handle])
    }
}
