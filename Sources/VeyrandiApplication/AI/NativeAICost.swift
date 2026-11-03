public import Foundation

/// Prices of one model from a provider's model list, in US dollars per token, with the date of the list.
public struct NativeAIPricing: Hashable, Sendable {
    public let promptUSDPerToken: Decimal
    public let completionUSDPerToken: Decimal
    public let listedAt: Date

    /// Prices are read from their exact decimal text, never through `Double`.
    public init?(prompt: String?, completion: String?, listedAt: Date) {
        let posix = Locale(identifier: "en_US_POSIX")
        guard let prompt, let completion, let promptValue = Decimal(string: prompt, locale: posix),
            let completionValue = Decimal(string: completion, locale: posix), !promptValue.isNaN,
            !completionValue.isNaN, promptValue >= 0, completionValue >= 0
        else { return nil }
        promptUSDPerToken = promptValue; completionUSDPerToken = completionValue; self.listedAt = listedAt
    }
}

/// A dated estimate before a request. It is never presented as the provider's charge.
public enum NativeAICostEstimate {
    /// Fixed instructions and the schema of a request, counted as input tokens.
    static let overheadTokens = 1_000

    /// An upper bound of the charge: no tokenizer makes more tokens than UTF-8 bytes, so every byte of the input
    /// counts as one token, with the full output limit, rounded up at the fourth decimal.
    public static func maximum(inputBytes: Int, maxOutputTokens: Int, pricing: NativeAIPricing) -> Decimal {
        let input = Decimal(overheadTokens + inputBytes)
        var value = input * pricing.promptUSDPerToken + Decimal(maxOutputTokens) * pricing.completionUSDPerToken
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, 4, .up)
        return rounded
    }
}
