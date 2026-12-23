import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func amounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let afterTotal = #"(?<=(?i:total|sum|due|to pay|итог|итого|всего|сумма|к оплате|a pagar|importe|monto|suma):)"#
        let before = #"(?:(?<![\p{L}\d.,:/*•])|(?<=\p{Lu}{3})|(?<=S/)|"# + afterTotal + ")"
        let pattern = before + #"(?>"# + integer + #"(?:[.,]\d+)*)(?![\d:/%])"#
        let regex = regex(pattern)
        var result: [AmountMatch] = []
        var weights: [Int] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                let canonical = canonicalNumber(String(text[range]), decimalSeparator: reading.decimalSeparator),
                let value = ExactDecimal(exactly: canonical)
            else { continue }
            if isWeight(after: range.upperBound, in: text) { continue }
            let suffix = currencyAfter(range.upperBound, in: text, home: reading.homeCurrency)
            if suffix == nil, let next = text[range.upperBound...].first, next.isLetter { continue }
            let prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
            if prefix == nil, range.lowerBound > text.startIndex,
                text[text.index(before: range.lowerBound)].isLetter
            {
                continue
            }
            let lower = prefix?.start ?? range.lowerBound
            let upper = suffix?.end ?? range.upperBound
            if prefix == nil, isProductWeight(after: range.upperBound, in: text) { weights.append(result.count) }
            result.append(.init(range: lower..<upper, value: value, currencyCode: prefix?.code ?? suffix?.code))
        }
        let hasPrice = result.indices.contains { index in
            !weights.contains(index)
                && (result[index].currencyCode != nil || text[result[index].range].contains { $0 == "." || $0 == "," })
        }
        if hasPrice { result = result.indices.filter { !weights.contains($0) }.map { result[$0] } }
        return result
    }

    static func canonicalNumber(_ token: String, decimalSeparator: Character? = nil) -> String? {
        let digits = token.filter { ![" ", "\u{00A0}", "\u{202F}"].contains($0) }
        let separators = digits.indices.filter { digits[$0] == "." || digits[$0] == "," }
        guard let last = separators.last else { return digits }
        let groups = digits.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "." || $0 == "," })
        guard groups.allSatisfy({ group in !group.isEmpty && group.allSatisfy { $0.isASCII } }) else { return nil }
        let kinds = Set(separators.map { digits[$0] })
        let tail = digits[digits.index(after: last)...]
        let decimal: Bool
        if kinds.count == 2 {
            guard separators.dropLast().allSatisfy({ digits[$0] != digits[last] }) else { return nil }
            decimal = true
        } else if separators.count > 1 {
            guard tail.count == 3 else { return nil }
            decimal = false
        } else if tail.count == 3 {
            guard digits[last] != decimalSeparator else { return nil }
            decimal = false
        } else {
            decimal = true
        }
        let integerGroups = decimal ? groups.dropLast() : groups[...]
        if integerGroups.count > 1 {
            guard (1...3).contains(integerGroups.first?.count ?? 0),
                integerGroups.dropFirst().allSatisfy({ $0.count == 3 })
            else { return nil }
        }
        let integer = integerGroups.joined()
        return decimal ? integer + "." + tail : integer
    }

    private static let symbols: [Character: String] = ["€": "EUR", "$": "USD", "₽": "RUB", "£": "GBP", "₾": "GEL"]
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))
    private static let wordCodes: Set<String> = ["ALL", "TOP", "CUP", "PEN", "MOP", "COP", "BAM", "MAD", "SOS", "BOB"]

    private static let pesoCodes: Set<String> = ["ARS", "CLP", "COP", "CUP", "DOP", "MXN", "PHP", "UYU"]

    private static func isCode(_ word: String, home: String?) -> Bool {
        word == word.uppercased() && isoCodes.contains(word) && (!wordCodes.contains(word) || word == home)
    }

    private static func isWeight(after index: String.Index, in text: String) -> Bool {
        matches(#"^[ \u00A0]?(?:pounds?\s+of|libras?\s+de)(?!\p{L})"#, in: String(text[index...].prefix(16)))
    }

    private static func isProductWeight(after index: String.Index, in text: String) -> Bool {
        let words = #"of|for|on|at|in|to|from|per|each|and|or|a|an|the|by|with"#
        return matches(
            #"^[ \u00A0]?pounds?[ \u00A0]+(?!(?:"# + words + #")(?!\p{L}))\p{L}"#,
            in: String(text[index...].prefix(24)))
    }

    private static func currencyBefore(
        _ index: String.Index, in text: String, home: String?
    ) -> (start: String.Index, code: String)? {
        var cursor = index
        if cursor > text.startIndex, text[text.index(before: cursor)] == " " { cursor = text.index(before: cursor) }
        guard cursor > text.startIndex else { return nil }
        let symbolIndex = text.index(before: cursor)
        if let code = symbolCode(text[symbolIndex], home: home) { return (symbolIndex, code) }
        if text[..<cursor].hasSuffix("S/") { return (text.index(cursor, offsetBy: -2), "PEN") }
        let word = text[..<cursor].reversed().prefix { $0.isLetter }
        guard word.count == 3 else { return nil }
        let start = text.index(cursor, offsetBy: -3)
        let code = String(text[start..<cursor])
        guard isCode(code, home: home) else { return nil }
        return (start, code)
    }

    private static func currencyAfter(
        _ index: String.Index, in text: String, home: String?
    ) -> (end: String.Index, code: String)? {
        var cursor = index
        while cursor < text.endIndex, [" ", "\u{00A0}", "\u{202F}"].contains(text[cursor]) {
            cursor = text.index(after: cursor)
        }
        guard cursor < text.endIndex else { return nil }
        if let code = symbolCode(text[cursor], home: home) { return (text.index(after: cursor), code) }
        let word = text[cursor...].prefix { $0.isLetter }
        guard !word.isEmpty else { return nil }
        let code: String
        if let known = currencyWord(word.lowercased(), home: home) {
            code = known
        } else if word.count == 3, isCode(String(word), home: home) {
            code = String(word)
        } else {
            return nil
        }
        var end = word.endIndex
        if end < text.endIndex, text[end] == "." { end = text.index(after: end) }
        return (end, code)
    }

    private static func symbolCode(_ character: Character, home: String?) -> String? {
        if character == "$", let home, pesoCodes.contains(home) { return home }
        if let code = symbols[character] { return code }
        let currencySymbol = character.unicodeScalars.first?.properties.generalCategory == .currencySymbol
        return currencySymbol ? unknownCurrencyCode : nil
    }

    private static let currencyWords: [String: [String]] = [
        "EUR": ["eur", "euro", "euros", "евро"],
        "USD": ["usd", "dollar", "dollars", "доллар", "доллара", "долларов", "dólar", "dólares", "dolar", "dolares"],
        "RUB": ["rub", "руб", "рубль", "рубля", "рублей", "р"],
        "GEL": ["gel", "lari", "лари"],
        "GBP": ["gbp", "pound", "pounds"],
        "PLN": ["pln", "zł", "zl", "złoty"],
        "CHF": ["chf"],
        "PEN": ["sol", "soles"],
        "BOB": ["boliviano", "bolivianos"],
        "PYG": ["guaraní", "guaraníes"],
        "GTQ": ["quetzal", "quetzales"],
        "CRC": ["colón", "colones"],
        "HNL": ["lempira", "lempiras"],
        "NIO": ["córdoba", "córdobas"],
        "VES": ["bolívar", "bolívares"],
        "PAB": ["balboa", "balboas"],
        "BRL": ["real", "reales"],
        unknownCurrencyCode: ["kr", "fr", "lei", "lira", "yen", "yuan", "rupee", "rupees"],
    ]

    private static func currencyWord(_ word: String, home: String?) -> String? {
        if ["peso", "pesos"].contains(word) {
            return home.flatMap { pesoCodes.contains($0) ? $0 : nil } ?? unknownCurrencyCode
        }
        return currencyWords.first { $0.value.contains(word) }?.key
    }

}
