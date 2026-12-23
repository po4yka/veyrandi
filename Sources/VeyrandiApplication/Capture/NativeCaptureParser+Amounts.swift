import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func amounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let afterTotal = #"(?<=(?i:total|sum|due|to pay|итог|итого|всего|сумма|к оплате):)"#
        let before = #"(?:(?<![[\p{L}&&[^\p{Han}]]\d.,:/*•])|(?<=\p{Lu}{3})|"# + afterTotal + ")"
        let pattern = before + #"(?>"# + integer + #"(?:[.,]\d+)*)(?![\d:/%])"#
        let regex = regex(pattern)
        var result: [AmountMatch] = []
        var weights: [Int] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                result.last.map({ $0.range.upperBound <= range.lowerBound }) ?? true,
                let canonical = canonicalNumber(String(text[range]), decimalSeparator: reading.decimalSeparator),
                let value = ExactDecimal(exactly: canonical)
            else { continue }
            if isWeight(after: range.upperBound, in: text) { continue }
            let scaled = scaled(value, after: range.upperBound, in: text)
            let suffix = currencyAfter(scaled.end, in: text, home: reading.homeCurrency)
            if suffix == nil, let next = text[scaled.end...].first,
                NativeEastAsianText.joinsWords(next) || counters.contains(next)
            {
                continue
            }
            let prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
            if prefix == nil, range.lowerBound > text.startIndex,
                NativeEastAsianText.joinsWords(text[text.index(before: range.lowerBound)])
            {
                continue
            }
            let lower = prefix?.start ?? range.lowerBound
            let upper = suffix?.end ?? scaled.end
            if prefix == nil, isProductWeight(after: scaled.end, in: text) { weights.append(result.count) }
            result.append(.init(range: lower..<upper, value: scaled.value, currencyCode: prefix?.code ?? suffix?.code))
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
    private static let counters = Set("個杯張次份本件位人號日月年歲碗瓶包盒雙臺台部筆週周點天")
    private static let scales: [Character: Int] = ["千": 3, "萬": 4, "億": 8]
    private static let localWords = ["塊錢", "元", "塊", "圓"]
    private static let namedWords: [(String, String)] = [
        ("新台幣", "TWD"), ("新臺幣", "TWD"), ("台幣", "TWD"), ("臺幣", "TWD"), ("港幣", "HKD"), ("港元", "HKD"),
        ("美元", "USD"), ("美金", "USD"), ("日圓", "JPY"), ("日幣", "JPY"), ("歐元", "EUR"), ("英鎊", "GBP"),
        ("人民幣", "CNY"), ("盧布", "RUB"),
    ]
    private static let dollarPrefixes = [("NT$", "TWD"), ("HK$", "HKD"), ("US$", "USD"), ("NTD", "TWD")]

    private static func scaled(
        _ value: ExactDecimal, after index: String.Index, in text: String
    ) -> (value: ExactDecimal, end: String.Index) {
        guard index < text.endIndex, let places = scales[text[index]] else {
            return (value, index)
        }
        var product = value.decimalValue * pow(10 as Decimal, places)
        var end = text.index(after: index)
        let rest = text[end...].prefix { $0.isASCII && $0.isNumber }
        if places == 4, rest.count == 4, let remainder = Decimal(string: String(rest)) {
            product += remainder
            end = rest.endIndex
        }
        guard let scaled = ExactDecimal(exactly: "\(product)") else { return (value, index) }
        return (scaled, end)
    }

    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))
    private static let wordCodes: Set<String> = ["ALL", "TOP", "CUP", "PEN", "MOP", "COP", "BAM", "MAD", "SOS", "BOB"]

    private static func isCode(_ word: String, home: String?) -> Bool {
        word == word.uppercased() && isoCodes.contains(word) && (!wordCodes.contains(word) || word == home)
    }

    private static func isWeight(after index: String.Index, in text: String) -> Bool {
        matches(#"^[ \u00A0]?pounds?\s+of(?!\p{L})"#, in: String(text[index...].prefix(16)))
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
        let head = text[..<cursor]
        if let (word, code) = (dollarPrefixes + namedWords).first(where: { head.hasSuffix($0.0) }) {
            return (text.index(cursor, offsetBy: -word.count), code)
        }
        let symbolIndex = text.index(before: cursor)
        if let code = symbolCode(text[symbolIndex], home: home) { return (symbolIndex, code) }
        let word = head.reversed().prefix { NativeEastAsianText.joinsWords($0) }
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
        let tail = text[cursor...]
        if let (word, code) = namedWords.first(where: { tail.hasPrefix($0.0) }) {
            return (text.index(cursor, offsetBy: word.count), code)
        }
        if let word = localWords.first(where: { tail.hasPrefix($0) }) {
            return (text.index(cursor, offsetBy: word.count), home ?? unknownCurrencyCode)
        }
        let word = tail.prefix { NativeEastAsianText.joinsWords($0) }
        guard !word.isEmpty else { return nil }
        let code: String
        if word == "NTD" {
            code = "TWD"
        } else if let known = currencyWord(word.lowercased()) {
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
        if character == "$", let home, ["TWD", "HKD"].contains(home) { return home }
        if let code = symbols[character] { return code }
        let currencySymbol = character.unicodeScalars.first?.properties.generalCategory == .currencySymbol
        return currencySymbol ? unknownCurrencyCode : nil
    }

    private static func currencyWord(_ word: String) -> String? {
        if ["eur", "usd", "rub", "gbp", "gel", "pln", "chf"].contains(word) { return word.uppercased() }
        if ["euro", "euros", "евро"].contains(word) { return "EUR" }
        if ["dollar", "dollars", "доллар", "доллара", "долларов"].contains(word) { return "USD" }
        if ["руб", "рубль", "рубля", "рублей", "р"].contains(word) { return "RUB" }
        if ["lari", "лари"].contains(word) { return "GEL" }
        if ["pound", "pounds"].contains(word) { return "GBP" }
        if ["zł", "zl", "złoty"].contains(word) { return "PLN" }
        if ["kr", "fr", "lei", "lira", "yen", "yuan", "rupee", "rupees"].contains(word) { return unknownCurrencyCode }
        return nil
    }

}
