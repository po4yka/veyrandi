public import Foundation

public struct NativeAIPricing: Hashable, Sendable {
    public enum Source: Hashable, Sendable {
        case modelList
        case priceTable
    }

    public struct Rates: Hashable, Sendable {
        public let prompt: Decimal
        public let completion: Decimal
        public init(prompt: Decimal, completion: Decimal) { self.prompt = prompt; self.completion = completion }

        func cost(input: Int, output: Int) -> Decimal { Decimal(input) * prompt + Decimal(output) * completion }
    }

    public struct LongContext: Hashable, Sendable {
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

    public init?(prompt: String?, completion: String?, listedAt: Date) {
        guard let prompt = Self.decimal(prompt), let completion = Self.decimal(completion) else { return nil }
        self.init(
            standard: .init(prompt: prompt, completion: completion), longContext: nil, listedAt: listedAt,
            source: .modelList)
    }

    public init(standard: Rates, longContext: LongContext?, listedAt: Date, source: Source) {
        self.standard = standard; self.longContext = longContext; self.listedAt = listedAt; self.source = source
    }

    public func rates(inputTokens: Int) -> Rates {
        if let longContext, inputTokens > longContext.threshold { return longContext.rates }
        return standard
    }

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

public enum NativeAICostEstimate {
    static let overheadTokens = 1_000

    public static func maximum(inputBytes: Int, maxOutputTokens: Int, pricing: NativeAIPricing) -> Decimal {
        maximum(inputTokens: overheadTokens + inputBytes, maxOutputTokens: maxOutputTokens, pricing: pricing)
    }

    public static func maximum(inputTokens: Int, maxOutputTokens: Int, pricing: NativeAIPricing) -> Decimal {
        NativeAIPricing.rounded(
            pricing.rates(inputTokens: inputTokens).cost(input: inputTokens, output: maxOutputTokens), scale: 4, .up)
    }
}
