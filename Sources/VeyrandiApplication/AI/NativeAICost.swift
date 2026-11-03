public import Foundation

/// Prices of one model in US dollars per token, with the date and the source of the prices. Some models have a
/// higher price for the whole request when its input is longer than a threshold.
public struct NativeAIPricing: Hashable, Sendable {
    public enum Source: Hashable, Sendable {
        /// The provider's model list, read at `listedAt`.
        case modelList
        /// The price table in this app, copied from the provider's price page on `listedAt`.
        case priceTable
    }

    public struct LongContext: Hashable, Sendable {
        /// Input tokens above this count use the long-context prices.
        public let threshold: Int
        public let promptUSDPerToken: Decimal
        public let completionUSDPerToken: Decimal
    }

    public let promptUSDPerToken: Decimal
    public let completionUSDPerToken: Decimal
    public let longContext: LongContext?
    public let listedAt: Date
    public let source: Source

    /// Prices are read from their exact decimal text, never through `Double`.
    public init?(prompt: String?, completion: String?, listedAt: Date) {
        guard let prompt = Self.decimal(prompt), let completion = Self.decimal(completion) else { return nil }
        self.init(
            prompt: prompt, completion: completion, longContext: nil, listedAt: listedAt, source: .modelList)
    }

    init(prompt: Decimal, completion: Decimal, longContext: LongContext?, listedAt: Date, source: Source) {
        promptUSDPerToken = prompt; completionUSDPerToken = completion; self.longContext = longContext
        self.listedAt = listedAt; self.source = source
    }

    /// The prices per token for a request with this many input tokens.
    public func rates(inputTokens: Int) -> (prompt: Decimal, completion: Decimal) {
        if let longContext, inputTokens > longContext.threshold {
            return (longContext.promptUSDPerToken, longContext.completionUSDPerToken)
        }
        return (promptUSDPerToken, completionUSDPerToken)
    }

    static func decimal(_ text: String?) -> Decimal? {
        guard let text, let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN,
            value >= 0
        else { return nil }
        return value
    }
}

/// Dated estimates and calculated charges. Neither is ever presented as the provider's reported charge.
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
        let rates = pricing.rates(inputTokens: inputTokens)
        return rounded(
            Decimal(inputTokens) * rates.prompt + Decimal(maxOutputTokens) * rates.completion, scale: 4, .up)
    }

    /// The charge of reported tokens at the dated prices, or nil when the provider did not report both counts.
    /// Output tokens include reasoning tokens, which the providers bill as output.
    public static func charge(of usage: NativeAIUsage, pricing: NativeAIPricing) -> Decimal? {
        guard let input = usage.inputTokens, let output = usage.outputTokens, input >= 0, output >= 0 else {
            return nil
        }
        let rates = pricing.rates(inputTokens: input)
        return rounded(Decimal(input) * rates.prompt + Decimal(output) * rates.completion, scale: 6, .plain)
    }

    static func rounded(_ value: Decimal, scale: Int, _ mode: NSDecimalNumber.RoundingMode) -> Decimal {
        var value = value
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, mode)
        return result
    }
}
