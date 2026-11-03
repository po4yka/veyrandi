public import Foundation

/// A calendar month of this device, such as 2026-11.
public struct NativeAIUsageMonth: Hashable, Sendable, Codable {
    public let year: Int
    public let month: Int

    public init(_ instant: Date, calendar: Calendar = .current) {
        let parts = calendar.dateComponents([.year, .month], from: instant)
        year = parts.year ?? 0; month = parts.month ?? 0
    }

    public var key: String { String(format: "%04d-%02d", year, month) }
}

/// The use of one provider in one month, as this device recorded it. The provider account is the record of
/// the charge; requests on other devices or apps are not here.
public struct NativeAIUsageTotal: Hashable, Sendable {
    public var requests = 0
    public var inputTokens = 0
    public var outputTokens = 0
    /// The sum of reported charges and of charges calculated at dated prices.
    public var chargeUSD: Decimal = 0
    /// Requests without a reported or a calculated charge. Their charge is not in `chargeUSD`.
    public var unpricedRequests = 0

    public init() {}

    public mutating func add(_ usage: NativeAIUsage) {
        requests += 1
        inputTokens += max(usage.inputTokens ?? 0, 0)
        outputTokens += max(usage.outputTokens ?? 0, 0)
        if let charge = usage.chargeUSD { chargeUSD += charge } else { unpricedRequests += 1 }
    }
}

/// Prices each answer of the person's provider and adds it to the total of its month. A request that fails is
/// not recorded, because the provider reports no usage for it.
public struct NativeAIMeteredService: NativeAIService {
    let base: any NativeAIService
    let store: any NativeAIPreferencesStore
    let now: @Sendable () -> Date

    public init(
        _ base: any NativeAIService, store: any NativeAIPreferencesStore,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.base = base; self.store = store; self.now = now
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse {
        var response = try await base.generate(request, provider: provider)
        guard let usage = response.usage else { return response }
        let catalog = try? await store.catalog(for: provider)
        let priced = usage.priced(
            NativeAIPriceList.pricing(provider: provider, model: request.model, catalog: catalog))
        response.usage = priced
        // The answer is already paid for, so a failed record does not fail the request.
        try? await store.recordUsage(priced, provider: provider, month: NativeAIUsageMonth(now()))
        return response
    }

    public func countInputTokens(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> Int? {
        try await base.countInputTokens(request, provider: provider)
    }

    public func connect(key: String, provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        try await base.connect(key: key, provider: provider)
    }

    public func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        try await base.account(provider)
    }

    public func removeKey(_ provider: NativeAIProvider) async throws { try await base.removeKey(provider) }

    public func catalog(_ provider: NativeAIProvider, at instant: Date) async throws -> NativeAIModelCatalog {
        try await base.catalog(provider, at: instant)
    }

    public func exchangeOpenRouterCode(_ code: String, verifier: String) async throws -> NativeAIAccountFacts {
        try await base.exchangeOpenRouterCode(code, verifier: verifier)
    }
}
