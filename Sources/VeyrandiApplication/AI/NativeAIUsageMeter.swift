public import Foundation

public struct NativeAIUsageMonth: Hashable, Sendable, Codable {
    public let year: Int
    public let month: Int

    public init(_ instant: Date, calendar: Calendar = .current) {
        let parts = calendar.dateComponents([.year, .month], from: instant)
        year = parts.year ?? 0; month = parts.month ?? 0
    }

    public var key: String { String(format: "%04d-%02d", year, month) }
}

public struct NativeAIUsageTotal: Hashable, Sendable {
    public var requests = 0
    public var inputTokens = 0
    public var outputTokens = 0
    public var chargeUSD: Decimal = 0
    public var unpricedRequests = 0
    public var heldUSD: Decimal = 0
    public var unknownRequests = 0
    public var approximateUnknownUSD: Decimal = 0

    public init() {}

    public mutating func add(_ usage: NativeAIUsage) {
        requests += 1
        inputTokens += max(usage.inputTokens ?? 0, 0)
        outputTokens += max(usage.outputTokens ?? 0, 0)
        if let charge = usage.chargeUSD { chargeUSD += charge } else { unpricedRequests += 1 }
    }
}

public struct NativeAIMeteredService: NativeAIService {
    let base: any NativeAIService
    let store: any NativeAIPreferencesStore
    let now: @Sendable () -> Date

    public init(
        _ base: any NativeAIService, store: any NativeAIPreferencesStore,
        now: @escaping @Sendable () -> Date
    ) {
        self.base = base; self.store = store; self.now = now
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse {
        try await metered(request, provider: provider, partial: nil)
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async throws -> NativeAIStructuredResponse {
        try await metered(request, provider: provider, partial: partial)
    }

    private func metered(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: (@Sendable (String) async -> Void)?
    ) async throws -> NativeAIStructuredResponse {
        if provider == .chatGPTPlan {
            if let partial { return try await base.generate(request, provider: provider, partial: partial) }
            return try await base.generate(request, provider: provider)
        }
        let month = NativeAIUsageMonth(now())
        let catalog = await priceCatalog(request, provider: provider)
        let pricing = NativeAIPriceList.pricing(provider: provider, model: request.model, catalog: catalog)
        let held = try await hold(request, provider: provider, pricing: pricing, month: month)
        let usageBefore = await keyUsage(provider, matching: request.credentialHandle)
        var response: NativeAIStructuredResponse
        do {
            response =
                if let partial {
                    try await base.generate(request, provider: provider, partial: partial)
                } else {
                    try await base.generate(request, provider: provider)
                }
        } catch {
            if error is CancellationError || (error as? NativeAIFailure)?.mayHaveCharge == false {
                if let held { await release(held, provider: provider, month: month) }
            } else {
                await recordUnknownCharge(
                    usageBefore: usageBefore, provider: provider, handle: request.credentialHandle, month: month)
            }
            throw error
        }
        guard let usage = response.usage else { return response }
        let priced = usage.priced(pricing)
        response.usage = priced
        do {
            try await store.recordUsage(priced, provider: provider, month: month)
        } catch {
            NativeFailureLog.record("AI usage record", error)
            return response
        }
        if let held, priced.chargeUSD != nil { await release(held, provider: provider, month: month) }
        return response
    }

    private func priceCatalog(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async -> NativeAIModelCatalog? {
        do {
            return try await store.catalog(for: provider, matching: request.credentialHandle)
        } catch {
            NativeFailureLog.record("AI usage price catalog", error)
            return nil
        }
    }

    private func recordUnknownCharge(
        usageBefore: Decimal?, provider: NativeAIProvider, handle: UUID?, month: NativeAIUsageMonth
    ) async {
        var approximate: Decimal?
        if let usageBefore, let usageAfter = await keyUsage(provider, matching: handle), usageAfter >= usageBefore {
            approximate = usageAfter - usageBefore
        }
        do {
            try await store.recordUnknownCharge(approximateUSD: approximate, provider: provider, month: month)
        } catch {
            NativeFailureLog.record("AI usage unknown charge", error)
        }
    }

    private func release(_ held: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) async {
        do {
            try await store.release(held, provider: provider, month: month)
        } catch {
            NativeFailureLog.record("AI usage release", error)
        }
    }

    private func keyUsage(_ provider: NativeAIProvider, matching handle: UUID?) async -> Decimal? {
        guard provider == .openRouter, let handle else { return nil }
        let text: String?
        do {
            text = try await base.account(provider, matching: handle).usageUSD
        } catch {
            NativeFailureLog.record("AI usage key balance", error)
            return nil
        }
        guard let text, let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN,
            value >= 0
        else { return nil }
        return value
    }

    private func hold(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider, pricing: NativeAIPricing?,
        month: NativeAIUsageMonth
    ) async throws -> Decimal? {
        let limit: Decimal?
        do { limit = try await store.read().monthlyLimitUSD } catch { throw NativeAIFailure.limitUnchecked }
        guard let limit else { return nil }
        guard let pricing else { throw NativeAIFailure.limitUnchecked }
        let estimate = NativeAICostEstimate.maximum(
            inputBytes: request.estimateBytes, maxOutputTokens: request.maxOutputTokens, pricing: pricing)
        let held: Bool
        do { held = try await store.hold(estimate, provider: provider, month: month, limit: limit) } catch {
            throw NativeAIFailure.limitUnchecked
        }
        guard held else { throw NativeAIFailure.overLimit }
        return estimate
    }

    public func countInputTokens(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> Int? {
        try await base.countInputTokens(request, provider: provider)
    }

    public func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws
        -> NativeAIAccountFacts
    {
        try await base.connect(key: key, provider: provider, handle: handle)
    }

    public func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        try await base.account(provider)
    }

    public func account(_ provider: NativeAIProvider, matching handle: UUID) async throws -> NativeAIAccountFacts {
        try await base.account(provider, matching: handle)
    }

    public func storedHandles(_ provider: NativeAIProvider) async throws -> Set<UUID> {
        try await base.storedHandles(provider)
    }
    public func removeKey(_ provider: NativeAIProvider, handle: UUID) async throws {
        try await base.removeKey(provider, handle: handle)
    }

    public func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws
        -> NativeAIModelCatalog
    {
        try await base.catalog(provider, handle: handle, at: instant)
    }

    public func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) async throws
        -> NativeAIAccountFacts
    {
        try await base.exchangeOpenRouterCode(code, verifier: verifier, handle: handle)
    }
}

public enum NativeAILimit {
    public static func parse(_ text: String) -> Decimal? {
        let trimmed = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let parts = trimmed.components(separatedBy: ".")
        guard parts.count <= 2, let whole = parts.first, !whole.isEmpty, whole.allSatisfy(\.isASCIIDigit) else {
            return nil
        }
        var plain = whole
        if parts.count == 2 {
            let cents = parts[1]
            guard (1...2).contains(cents.count), cents.allSatisfy(\.isASCIIDigit) else { return nil }
            plain += "." + cents
        }
        guard let value = Decimal(string: plain, locale: Locale(identifier: "en_US_POSIX")), value > 0 else {
            return nil
        }
        return value
    }

    public static func text(_ value: Decimal, decimalSeparator: String) -> String {
        NSDecimalNumber(decimal: value).description(withLocale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: ".", with: decimalSeparator)
    }
}

extension Character {
    fileprivate var isASCIIDigit: Bool { isASCII && isNumber }
}

extension NativeAIPreferencesStore {
    public func hold(
        _ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal
    ) async throws -> Bool { true }
    public func release(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) async throws {}
    public func recordUnknownCharge(
        approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws {}
}
