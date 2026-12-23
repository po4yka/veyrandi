import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func amounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let afterTotal = #"(?<=(?i:total|sum|due|to pay|итог|итого|всего|сумма|к оплате|合计|总计|总额|总价|实付|应付|金额):)"#
        let before =
            #"(?<!尾号|卡号|单号)"#
            + #"(?:(?<![[\p{L}--[\p{Han}\p{Hiragana}\p{Katakana}]]\d.,:/*•])|(?<=\p{Lu}{3})|"# + afterTotal + ")"
        let pattern = before + #"(?>"# + integer + #"(?:[.,．]\d+|，\d{3}(?!\d))*)(?![\d:/%：％])"#
        let regex = regex(pattern)
        var result: [AmountMatch] = []
        var weights: [Int] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                let canonical = canonicalNumber(String(text[range]), decimalSeparator: reading.decimalSeparator),
                var value = ExactDecimal(exactly: canonical)
            else { continue }
            var end = range.upperBound
            if let unit = multiplier(after: end, in: text), let scaled = product(value, unit.factor) {
                value = scaled
                end = unit.end
            }
            if isWeight(after: end, in: text) { continue }
            let suffix = currencyAfter(end, in: text, home: reading.homeCurrency)
            if suffix == nil, let next = text[end...].first, next.isSpacedLetter { continue }
            let prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
            if prefix == nil, range.lowerBound > text.startIndex,
                text[text.index(before: range.lowerBound)].isSpacedLetter
            {
                continue
            }
            let yenSign = prefix.map { "¥￥".contains(text[$0.start]) } ?? false
            let code = yenSign ? suffix?.code ?? prefix?.code : prefix?.code ?? suffix?.code
            let lower = prefix?.start ?? range.lowerBound
            let upper = suffix?.end ?? end
            if prefix == nil,
                isProductWeight(after: end, in: text) || suffix == nil && countsThings(after: end, in: text)
            {
                weights.append(result.count)
            }
            result.append(.init(range: lower..<upper, value: value, currencyCode: code))
        }
        let hasPrice = result.indices.contains { index in
            !weights.contains(index)
                && (result[index].currencyCode != nil || text[result[index].range].contains { $0 == "." || $0 == "," })
        }
        if hasPrice { result = result.indices.filter { !weights.contains($0) }.map { result[$0] } }
        return result
    }

    private static let multipliers: [(word: String, factor: String)] = [
        ("万", "10000"), ("亿", "100000000"), ("千", "1000"), ("百", "100"), ("毛", "0.1"), ("角", "0.1"),
    ]

    private static func multiplier(after index: String.Index, in text: String) -> (end: String.Index, factor: String)? {
        let start = text[index...].drop(while: { $0 == " " }).startIndex
        guard let found = multipliers.first(where: { text[start...].hasPrefix($0.word) }) else { return nil }
        return (text.index(after: start), found.factor)
    }

    private static func product(_ value: ExactDecimal, _ factor: String) -> ExactDecimal? {
        do {
            return try value.multiplied(by: ExactDecimal(factor))
        } catch {
            return nil
        }
    }

    private static func countsThings(after index: String.Index, in text: String) -> Bool {
        text[index...].first.map { "个杯瓶份张件本只条位次天人斤月日号年点块公米度折".contains($0) } ?? false
    }

    static func halfwidth(_ text: String) -> String {
        text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
    }

    static func canonicalNumber(_ token: String, decimalSeparator: Character? = nil) -> String? {
        let digits = halfwidth(token).filter { ![" ", "\u{00A0}", "\u{202F}"].contains($0) }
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
        let symbolIndex = text.index(before: cursor)
        if let code = symbolCode(text[symbolIndex], home: home) { return (symbolIndex, code) }
        let head = text[..<cursor]
        if let named = chineseCurrencies.first(where: { head.hasSuffix($0.word) }) {
            return (text.index(cursor, offsetBy: -named.word.count), named.code)
        }
        let word = head.reversed().prefix { $0.isSpacedLetter }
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
        if let chinese = chineseCurrency(cursor, in: text, home: home) { return chinese }
        let word = text[cursor...].prefix { $0.isSpacedLetter }
        guard !word.isEmpty else { return nil }
        let code: String
        if let known = currencyWord(word.lowercased()) {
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

    private static let chineseCurrencies: [(word: String, code: String)] = [
        ("人民币", "CNY"), ("日元", "JPY"), ("美元", "USD"), ("美金", "USD"), ("欧元", "EUR"), ("港币", "HKD"),
        ("港元", "HKD"), ("英镑", "GBP"), ("卢布", "RUB"), ("澳元", "AUD"), ("加元", "CAD"), ("韩元", "KRW"),
        ("泰铢", "THB"), ("新台币", "TWD"), ("台币", "TWD"), ("新加坡元", "SGD"), ("新币", "SGD"), ("瑞郎", "CHF"),
    ]

    private static func chineseCurrency(
        _ start: String.Index, in text: String, home: String?
    ) -> (end: String.Index, code: String)? {
        let tail = text[start...]
        func end(_ word: String) -> String.Index { text.index(start, offsetBy: word.count) }
        if let named = chineseCurrencies.first(where: { tail.hasPrefix($0.word) }) {
            return (end(named.word), named.code)
        }
        let local = home.flatMap { ["TWD", "HKD", "MOP"].contains($0) ? $0 : nil } ?? "CNY"
        if let word = ["块钱", "元"].first(where: { tail.hasPrefix($0) }) { return (end(word), local) }
        guard tail.first == "块", !tail.dropFirst().prefix(1).contains(where: { "蛋糕糖肉豆饼砖石布表地巧".contains($0) })
        else { return nil }
        return (end("块"), local)
    }

    private static func symbolCode(_ character: Character, home: String?) -> String? {
        if let code = symbols[character] { return code }
        if "¥￥".contains(character), let home, ["CNY", "JPY"].contains(home) { return home }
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
