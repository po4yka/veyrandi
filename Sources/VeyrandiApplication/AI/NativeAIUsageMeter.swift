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
    /// Upper estimates of sends whose charge is not known: running, unanswered, or answered without a charge.
    /// A monthly limit counts them with `chargeUSD`.
    public var heldUSD: Decimal = 0
    /// Requests whose charge stayed unknown, and the approximate charge of those that the key's usage could show.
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

/// Checks the monthly limit before each send, prices each answer of the person's provider and adds it to the total
/// of its month. A failed request reports no usage; when it may have been charged, its estimate stays held.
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
        try await metered(request, provider: provider, partial: nil)
    }

    /// A streamed send has the same limit check, hold and usage record as a whole one.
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
        // One month for the check and the record, so a send at a month end counts in one month only.
        let month = NativeAIUsageMonth(now())
        let catalog = try? await store.catalog(for: provider)
        let pricing = NativeAIPriceList.pricing(provider: provider, model: request.model, catalog: catalog)
        let held = try await hold(request, provider: provider, pricing: pricing, month: month)
        let usageBefore = await keyUsage(provider)
        var response: NativeAIStructuredResponse
        do {
            response =
                if let partial {
                    try await base.generate(request, provider: provider, partial: partial)
                } else {
                    try await base.generate(request, provider: provider)
                }
        } catch let failure as NativeAIFailure where !failure.mayHaveCharge {
            if let held { try? await store.release(held, provider: provider, month: month) }
            throw failure
        } catch let failure as NativeAIFailure {
            // The charge is unknown. OpenRouter shows a change in the key's usage, which other apps can also cause.
            var approximate: Decimal?
            if let usageBefore, let usageAfter = await keyUsage(provider), usageAfter >= usageBefore {
                approximate = usageAfter - usageBefore
            }
            try? await store.recordUnknownCharge(approximateUSD: approximate, provider: provider, month: month)
            throw failure
        }
        // Without a known charge, the held estimate stays and counts against the limit.
        guard let usage = response.usage else { return response }
        let priced = usage.priced(pricing)
        response.usage = priced
        // The answer is already paid for, so a failed record does not fail the request. The hold is released only
        // after the record, so a failed record keeps the estimate against the limit.
        guard (try? await store.recordUsage(priced, provider: provider, month: month)) != nil else { return response }
        if let held, priced.chargeUSD != nil { try? await store.release(held, provider: provider, month: month) }
        return response
    }

    /// The key's total usage, for OpenRouter only. The read sends no financial data and costs nothing.
    private func keyUsage(_ provider: NativeAIProvider) async -> Decimal? {
        guard provider == .openRouter, let text = try? await base.account(provider).usageUSD,
            let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN, value >= 0
        else { return nil }
        return value
    }

    /// Every send passes here first. With a limit, the store holds the upper estimate of the request when this
    /// month's charges and held estimates of every provider on this device leave room for it.
    private func hold(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider, pricing: NativeAIPricing?,
        month: NativeAIUsageMonth
    ) async throws -> Decimal? {
        let limit: Decimal?
        do { limit = try await store.read().monthlyLimitUSD } catch { throw NativeAIFailure.limitUnchecked }
        guard let limit else { return nil }
        guard let pricing else { throw NativeAIFailure.limitUnchecked }
        // Every byte of the instructions, the schema and the input counts as one token.
        let schema = (try? JSONEncoder().encode(request.schema).count) ?? 0
        let estimate = NativeAICostEstimate.maximum(
            inputBytes: request.instructions.utf8.count + schema + request.input.utf8.count,
            maxOutputTokens: request.maxOutputTokens, pricing: pricing)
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

/// The text of a monthly limit: dollars, with at most two decimals after the device's separator. No grouping,
/// sign or exponent, so the whole text is the amount.
public enum NativeAILimit {
    public static func parse(_ text: String, decimalSeparator: String) -> Decimal? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let parts = trimmed.components(separatedBy: decimalSeparator)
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
    /// A store without limit support holds nothing. The device store implements both in one critical section.
    public func hold(
        _ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal
    ) async throws -> Bool { true }
    public func release(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) async throws {}
    public func recordUnknownCharge(
        approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws {}
}
