public import Foundation

/// Prices of one model in US dollars per token, with the date and the source of the prices. Some models have a
/// higher price for the whole request when its input is longer than a threshold.
///
/// Provider charges are billing facts of the person's provider account, not ledger amounts, so they use
/// Foundation `Decimal` with one explicit rounding (see `docs/numerical-contracts.md`). They never use `Double`.
public struct NativeAIPricing: Hashable, Sendable {
    public enum Source: Hashable, Sendable {
        /// The provider's model list, read at `listedAt`.
        case modelList
        /// The price table in this app, copied from the provider's price page on `listedAt`.
        case priceTable
    }

    /// The price of one input token and of one output token.
    public struct Rates: Hashable, Sendable {
        public let prompt: Decimal
        public let completion: Decimal
        public init(prompt: Decimal, completion: Decimal) { self.prompt = prompt; self.completion = completion }

        /// The cost of these token counts, before any rounding.
        func cost(input: Int, output: Int) -> Decimal { Decimal(input) * prompt + Decimal(output) * completion }
    }

    public struct LongContext: Hashable, Sendable {
        /// Input tokens above this count use the long-context prices.
        public let threshold: Int
        public let rates: Rates
        public init(threshold: Int, rates: Rates) { self.threshold = threshold; self.rates = rates }
    }

    public let standard: Rates
    public let longContext: LongContext?
    public let listedAt: Date
    public let source: Source

    public var promptUSDPerToken: Decimal { standard.prompt }
    public var completionUSDPerToken: Decimal { standard.completion }

    /// Prices are read from their exact decimal text, never through `Double`.
    public init?(prompt: String?, completion: String?, listedAt: Date) {
        guard let prompt = Self.decimal(prompt), let completion = Self.decimal(completion) else { return nil }
        self.init(
            standard: .init(prompt: prompt, completion: completion), longContext: nil, listedAt: listedAt,
            source: .modelList)
    }

    public init(standard: Rates, longContext: LongContext?, listedAt: Date, source: Source) {
        self.standard = standard; self.longContext = longContext; self.listedAt = listedAt; self.source = source
    }

    /// The prices per token for a request with this many input tokens.
    public func rates(inputTokens: Int) -> Rates {
        if let longContext, inputTokens > longContext.threshold { return longContext.rates }
        return standard
    }

    /// The charge of reported tokens at these prices, rounded at the sixth decimal, or nil when the provider did
    /// not report both counts. Output tokens include reasoning tokens, which the providers bill as output.
    public func charge(of usage: NativeAIUsage) -> Decimal? {
        guard let input = usage.inputTokens, let output = usage.outputTokens, input >= 0, output >= 0 else {
            return nil
        }
        return Self.rounded(rates(inputTokens: input).cost(input: input, output: output), scale: 6, .plain)
    }

    static func decimal(_ text: String?) -> Decimal? {
        guard let text, let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN,
            value >= 0
        else { return nil }
        return value
    }

    static func rounded(_ value: Decimal, scale: Int, _ mode: NSDecimalNumber.RoundingMode) -> Decimal {
        var value = value
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, mode)
        return result
    }
}

/// Dated upper bounds before a request. An estimate is never presented as the provider's reported charge.
public enum NativeAICostEstimate {
    /// Fixed instructions and the schema of a request, counted as input tokens.
    static let overheadTokens = 1_000

    /// An upper bound before a count: no tokenizer makes more tokens than UTF-8 bytes, so every byte of the input
    /// counts as one token, with the full output limit, rounded up at the fourth decimal.
    public static func maximum(inputBytes: Int, maxOutputTokens: Int, pricing: NativeAIPricing) -> Decimal {
        maximum(inputTokens: overheadTokens + inputBytes, maxOutputTokens: maxOutputTokens, pricing: pricing)
    }

    /// An upper bound after the provider counted the input: the counted input with the full output limit.
    public static func maximum(inputTokens: Int, maxOutputTokens: Int, pricing: NativeAIPricing) -> Decimal {
        NativeAIPricing.rounded(
            pricing.rates(inputTokens: inputTokens).cost(input: inputTokens, output: maxOutputTokens), scale: 4, .up)
    }
}
