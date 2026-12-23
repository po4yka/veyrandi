import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func amounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let afterTotal = #"(?<=(?i:total|sum|due|to pay|итог|итого|всего|сумма|к оплате|합계|총액|금액):)"#
        let before = #"(?:(?<![\p{L}\d.,:/*•])|(?<=\p{Lu}{3})|"# + afterTotal + ")"
        let pattern = before + #"(?>"# + integer + #"(?:[.,]\d+)*)(?![\d:/%])"#
        let regex = regex(pattern)
        let korean = koreanAmounts(in: text, excluding: excluded, integer: integer, reading: reading)
        let excluded = excluded + korean.map(\.range)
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
        return (result + korean).sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    private static func koreanAmounts(
        in text: String, excluding excluded: [Range<String.Index>], integer: String, reading: Reading
    ) -> [AmountMatch] {
        let number = integer + #"(?:[.,]\d+)*"#
        let currency = "(원(?!두|룸|피스)|달러|유로|엔(?!진)|위안)"
        let particle = "(?:(?:" + koreanParticles + #")(?!\p{L}))?"#
        let pattern =
            #"(?<![\d.,])((?>"# + number + "(?: ?[억만천백십](?: ?" + number + "(?= ?(?:[억만천백십]|" + currency
            + ")))?)*))(?: ?" + currency + particle
            + "|(?=(?:(?:" + koreanParticles + #")(?!\p{L}))|(?![\p{L}\d:/%])))"#
        let codes = ["원": "KRW", "달러": "USD", "유로": "EUR", "엔": "JPY", "위안": "CNY"]
        return regex(pattern).matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            guard let range = Range(match.range, in: text), let numbers = Range(match.range(at: 1), in: text),
                !excluded.contains(where: { $0.overlaps(range) })
            else { return nil }
            let suffix = Range(match.range(at: match.numberOfRanges - 1), in: text).flatMap { codes[String(text[$0])] }
            let prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
            let token = text[numbers]
            guard suffix != nil || token.contains(where: { "억만천백십".contains($0) }),
                let value = koreanValue(token, decimalSeparator: reading.decimalSeparator)
            else { return nil }
            return .init(
                range: (prefix?.start ?? range.lowerBound)..<range.upperBound, value: value,
                currencyCode: prefix?.code ?? suffix)
        }
    }

    private static func koreanValue(_ token: Substring, decimalSeparator: Character?) -> ExactDecimal? {
        let small: [Character: Decimal] = ["십": 10, "백": 100, "천": 1_000]
        let big: [Character: Decimal] = ["만": 10_000, "억": 100_000_000]
        var total = Decimal.zero, section = Decimal.zero
        var lastSmall = Decimal(10_000), lastBig = Decimal.greatestFiniteMagnitude
        var digits = ""
        func take() -> Decimal? {
            defer { digits = "" }
            guard digits.contains(where: \.isNumber) else { return .zero }
            return canonicalNumber(digits.trimmingCharacters(in: .whitespaces), decimalSeparator: decimalSeparator)
                .flatMap { Decimal(string: $0, locale: Locale(identifier: "en_US_POSIX")) }
        }
        for character in token {
            if let unit = small[character] {
                guard unit < lastSmall, let number = take() else { return nil }
                section += (number == 0 ? 1 : number) * unit
                lastSmall = unit
            } else if let unit = big[character] {
                guard unit < lastBig, let number = take() else { return nil }
                total += (section + number) * unit
                section = 0
                lastBig = unit
                lastSmall = 10_000
            } else {
                digits.append(character)
            }
        }
        guard let rest = take() else { return nil }
        return ExactDecimal(exactly: "\(total + section + rest)")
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

    private static let symbols: [Character: String] = [
        "€": "EUR", "$": "USD", "₽": "RUB", "£": "GBP", "₾": "GEL", "₩": "KRW", "￦": "KRW",
    ]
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
        if let code = symbolCode(text[symbolIndex]) { return (symbolIndex, code) }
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
        if let code = symbolCode(text[cursor]) { return (text.index(after: cursor), code) }
        let word = text[cursor...].prefix { $0.isLetter }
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

    private static func symbolCode(_ character: Character) -> String? {
        if let code = symbols[character] { return code }
        let currencySymbol = character.unicodeScalars.first?.properties.generalCategory == .currencySymbol
        return currencySymbol ? unknownCurrencyCode : nil
    }

    private static func currencyWord(_ word: String) -> String? {
        if ["eur", "usd", "rub", "gbp", "gel", "pln", "chf", "krw"].contains(word) { return word.uppercased() }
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
