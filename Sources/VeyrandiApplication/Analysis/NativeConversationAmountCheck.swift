import Foundation
import VeyrandiCore

/// Splits a sentence into text and amounts, and refuses any amount that the app did not calculate.
struct NativeConversationAmountCheck {
    private let values: [String: NativeConversationValue]
    private let records: [String: NativeConversationRecord]
    private let currencies: Set<String>

    /// Whole words: an abbreviation or a currency name that also occurs inside ordinary words.
    private static let exactWords: Set<String> = [
        "dollar", "dollars", "euro", "euros", "pound", "pounds", "lari", "ruble", "rubles", "rouble", "roubles",
        "cent", "cents", "buck", "bucks", "yen", "yuan", "bn", "mn", "евро", "лари", "иен", "йен", "юань", "юаней",
        "млн", "млрд", "трлн", "тыс", "руб", "долл", "коп",
    ]
    /// Parts of a word, so "полмиллиона" and "half-million" are refused too.
    private static let wordParts = [
        "hundred", "thousand", "million", "billion", "trillion", "тысяч", "миллион", "миллиард", "триллион", "рубл",
        "доллар",
    ]
    private static let wordStarts = ["сотн", "фунт", "копе", "центов"]
    /// An upper-case ISO code is a currency in any run. Lower-case codes are ordinary words, such as "all" or "try".
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

    init(values: [NativeConversationValue], records: [NativeConversationRecord]) {
        self.values = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0) })
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        currencies = Set(values.map(\.money.currency.code) + records.map(\.amount.currency.code))
    }

    func sentence(_ sentence: NativeConversationReply.Sentence) throws -> NativeConversationSentence {
        guard !sentence.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NativeAnalysisFailure.invalidOutput
        }
        var parts: [NativeConversationSentence.Part] = []
        var evidence: [NativeConversationSentence.Evidence] = []
        var rest = Substring(sentence.text)
        while let open = rest.firstIndex(of: "{") {
            try appendText(rest[..<open], to: &parts)
            let tail = rest[rest.index(after: open)...]
            guard let close = tail.firstIndex(of: "}") else { throw NativeAnalysisFailure.unverifiedAmount }
            let id = String(tail[..<close])
            if let value = values[id] {
                parts.append(.amount(value.money))
                evidence.append(.value(value))
            } else if let record = records[id] {
                parts.append(.amount(record.amount))
                evidence.append(.record(record))
            } else {
                throw NativeAnalysisFailure.unverifiedAmount
            }
            rest = tail[tail.index(after: close)...]
        }
        try appendText(rest, to: &parts)
        for id in sentence.evidence {
            if let value = values[id] {
                evidence.append(.value(value))
            } else if let record = records[id] {
                evidence.append(.record(record))
            } else {
                throw NativeAnalysisFailure.invalidOutput
            }
        }
        var unique: [NativeConversationSentence.Evidence] = []
        for item in evidence where !unique.contains(item) { unique.append(item) }
        return .init(parts: parts, evidence: unique)
    }

    private func appendText(_ text: Substring, to parts: inout [NativeConversationSentence.Part]) throws {
        guard !text.isEmpty else { return }
        guard !containsAmount(text) else { throw NativeAnalysisFailure.unverifiedAmount }
        parts.append(.text(String(text)))
    }

    private func containsAmount(_ text: Substring) -> Bool {
        if text.contains(where: { $0.isNumber || $0 == "}" }) { return true }
        if text.unicodeScalars.contains(where: { $0.properties.generalCategory == .currencySymbol }) { return true }
        return text.split(whereSeparator: { !$0.isLetter }).contains { word in
            let lower = word.lowercased()
            return Self.isoCodes.contains(String(word)) || currencies.contains(lower.uppercased())
                || Self.exactWords.contains(lower) || Self.wordParts.contains { lower.contains($0) }
                || Self.wordStarts.contains { lower.hasPrefix($0) }
        }
    }
}
