public import Foundation

public enum NativeAIPriceList {
    public static let openAIListedAt = Date(timeIntervalSince1970: 1_795_651_200)
    public static let anthropicListedAt = Date(timeIntervalSince1970: 1_797_984_000)

    private struct Row {
        let prompt: String, completion: String
        var long: (threshold: Int, prompt: String, completion: String)?
    }

    private static let openAI: [String: Row] = [
        "gpt-6.2-astra": .init(prompt: "8", completion: "40", long: (272_000, "16", "60")),
        "gpt-6.2-sol": .init(prompt: "2", completion: "10", long: (272_000, "4", "15")),
        "gpt-6-astra": .init(prompt: "10", completion: "50", long: (272_000, "20", "75")),
        "gpt-6-sol": .init(prompt: "2", completion: "10", long: (272_000, "4", "15")),
        "gpt-6.1-sol": .init(prompt: "2", completion: "10", long: (272_000, "4", "15")),
        "gpt-6.1-terra": .init(prompt: "1", completion: "5", long: (272_000, "2", "7.5")),
        "gpt-6-luna": .init(prompt: "0.1", completion: "0.5", long: (272_000, "0.2", "0.75")),
        "gpt-5.6-sol": .init(prompt: "4", completion: "20", long: (272_000, "8", "30")),
        "gpt-5.6-terra": .init(prompt: "2", completion: "12", long: (272_000, "4", "18")),
        "gpt-5.6-luna": .init(prompt: "0.2", completion: "1.2", long: (272_000, "0.4", "1.8")),
        "gpt-5.5": .init(prompt: "5", completion: "30", long: (272_000, "10", "45")),
        "gpt-5.4": .init(prompt: "2.5", completion: "15", long: (272_000, "5", "22.5")),
        "gpt-5.4-mini": .init(prompt: "0.75", completion: "4.5"),
        "gpt-5.4-nano": .init(prompt: "0.2", completion: "1.25"),
        "gpt-5.2": .init(prompt: "1.75", completion: "14"),
        "gpt-5.1": .init(prompt: "1.25", completion: "10"),
        "gpt-5-pro": .init(prompt: "15", completion: "120"),
        "gpt-5": .init(prompt: "1.25", completion: "10"),
        "gpt-5-mini": .init(prompt: "0.25", completion: "2"),
        "gpt-5-nano": .init(prompt: "0.05", completion: "0.4"),
        "gpt-4.1": .init(prompt: "2", completion: "8"),
        "gpt-4.1-mini": .init(prompt: "0.4", completion: "1.6"),
        "gpt-4o": .init(prompt: "2.5", completion: "10"),
        "gpt-4o-mini": .init(prompt: "0.15", completion: "0.6"),
    ]

    private static let anthropic: [String: Row] = [
        "claude-fable-5-2": .init(prompt: "8", completion: "40"),
        "claude-mythos-5-2": .init(prompt: "8", completion: "40"),
        "claude-fable-5-1": .init(prompt: "10", completion: "50"),
        "claude-mythos-5-1": .init(prompt: "10", completion: "50"),
        "claude-fable-5": .init(prompt: "10", completion: "50"),
        "claude-mythos-5": .init(prompt: "10", completion: "50"),
        "claude-opus-5-6": .init(prompt: "4", completion: "20"),
        "claude-opus-5-5": .init(prompt: "4", completion: "20"),
        "claude-opus-5": .init(prompt: "5", completion: "25"),
        "claude-opus-4-8": .init(prompt: "5", completion: "25"),
        "claude-opus-4-7": .init(prompt: "5", completion: "25"),
        "claude-opus-4-6": .init(prompt: "5", completion: "25"),
        "claude-opus-4-5": .init(prompt: "5", completion: "25"),
        "claude-sonnet-5-6": .init(prompt: "2", completion: "10"),
        "claude-sonnet-5-5": .init(prompt: "2", completion: "10"),
        "claude-sonnet-5": .init(prompt: "2", completion: "10"),
        "claude-sonnet-4-6": .init(prompt: "3", completion: "15"),
        "claude-sonnet-4-5": .init(prompt: "3", completion: "15"),
        "claude-haiku-5-5": .init(prompt: "0.1", completion: "0.5", long: (100_000, "0.5", "2.5")),
        "claude-haiku-4-5": .init(prompt: "1", completion: "5"),
    ]

    public static func pricing(provider: NativeAIProvider, model: String) -> NativeAIPricing? {
        let table: [String: Row], listedAt: Date
        switch provider {
        case .openAI: (table, listedAt) = (openAI, openAIListedAt)
        case .anthropic: (table, listedAt) = (anthropic, anthropicListedAt)
        case .openRouter, .chatGPTPlan: return nil
        }
        guard let row = table[model] ?? table[undated(model)] else { return nil }
        return pricing(row, listedAt: listedAt)
    }

    public static func pricing(
        provider: NativeAIProvider, model: String, catalog: NativeAIModelCatalog?
    ) -> NativeAIPricing? {
        let listed = catalog?.models.first { $0.id == model }
        let fetched = catalog.flatMap { catalog in
            NativeAIPricing(
                prompt: listed?.promptPriceUSD, completion: listed?.completionPriceUSD, listedAt: catalog.fetchedAt)
        }
        return fetched ?? pricing(provider: provider, model: model)
    }

    static func undated(_ model: String) -> String {
        for pattern in [#"-\d{4}-\d{2}-\d{2}$"#, #"-\d{8}$"#] {
            if let range = model.range(of: pattern, options: .regularExpression) {
                return String(model[..<range.lowerBound])
            }
        }
        return model
    }

    private static func pricing(_ row: Row, listedAt: Date) -> NativeAIPricing? {
        let million = Decimal(1_000_000)
        guard let prompt = NativeAIPricing.decimal(row.prompt), let completion = NativeAIPricing.decimal(row.completion)
        else { return nil }
        var long: NativeAIPricing.LongContext?
        if let tier = row.long {
            guard let longPrompt = NativeAIPricing.decimal(tier.prompt),
                let longCompletion = NativeAIPricing.decimal(tier.completion)
            else { return nil }
            long = .init(
                threshold: tier.threshold,
                rates: .init(prompt: longPrompt / million, completion: longCompletion / million))
        }
        return .init(
            standard: .init(prompt: prompt / million, completion: completion / million), longContext: long,
            listedAt: listedAt, source: .priceTable)
    }
}
