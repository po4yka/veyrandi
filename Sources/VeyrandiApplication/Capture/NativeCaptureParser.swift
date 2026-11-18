import Foundation
public import VeyrandiCore

/// The exact interpreter of captured text. It reads amounts and dates without `Double` and without a model, so a
/// model route can only propose names, kinds, and categories for passages that this parser confirms.
public enum NativeCaptureParser {
    public struct AmountMatch: Hashable, Sendable {
        public let range: Range<String.Index>
        public let value: ExactDecimal
        public let currencyCode: String?
    }

    public struct DateMatch: Hashable, Sendable {
        public let range: Range<String.Index>
        public let date: FinancialDate
    }

    /// How to read numbers and dates. A token that the context makes ambiguous gives no value.
    struct Reading: Sendable {
        /// The decimal separator of the input language. One such separator before three digits is ambiguous.
        let decimalSeparator: Character?
        /// A slash date reads month first in the United States.
        let monthFirst: Bool
        /// Speech gives separate numbers with spaces, so spoken text never groups digits by spaces.
        let spaceGroups: Bool
        /// The currency of the person's region. An ISO code that is also an English word counts only when it is
        /// this currency.
        let homeCurrency: String?

        /// Heard marks of a live transcript, before the input language is applied.
        static let voice = Self(decimalSeparator: nil, monthFirst: false, spaceGroups: false)

        init(decimalSeparator: Character?, monthFirst: Bool, spaceGroups: Bool, homeCurrency: String? = nil) {
            self.decimalSeparator = decimalSeparator; self.monthFirst = monthFirst; self.spaceGroups = spaceGroups
            self.homeCurrency = homeCurrency
        }

        init(_ input: NativeCaptureInput) {
            let locale = Locale(identifier: input.localeIdentifier)
            self.init(
                decimalSeparator: locale.decimalSeparator?.first, monthFirst: locale.region == .unitedStates,
                spaceGroups: input.source != .voice, homeCurrency: locale.currency?.identifier)
        }
    }

    /// The currency code of a token that names a currency this parser does not know. It never equals an account
    /// currency, so the card always needs a decision.
    public static let unknownCurrencyCode = "XXX"

    public static func parse(_ input: NativeCaptureInput) -> NativeCaptureResult {
        switch input.source {
        case .text, .voice: parseSentences(input)
        case .receipt: parseDocument(input)
        case .document: statementRows(input) ?? parseDocument(input)
        }
    }

    /// Candidate amounts and date words, for the heard marks of a live transcript. A mark makes no claim.
    public static func heardRanges(in text: String) -> [Range<String.Index>] {
        let dateRanges = dateCandidates(in: text, reading: .voice).map(\.range)
        let amountRanges = amounts(in: text, excluding: dateRanges, reading: .voice).map(\.range)
        return (dateRanges + amountRanges).sorted { $0.lowerBound < $1.lowerBound }
    }

    /// The number of amount candidates in a transcript, for "Analyze · N heard".
    public static func heardAmountCount(in text: String) -> Int {
        amounts(in: text, excluding: dateCandidates(in: text, reading: .voice).map(\.range), reading: .voice).count
    }

    // MARK: - Sentences (Text card and Voice)

    static func parseSentences(_ input: NativeCaptureInput) -> NativeCaptureResult {
        let reading = Reading(input)
        var items: [NativeCaptureItem] = []
        var notUnderstood: [String] = []
        for segment in segments(of: input.text) {
            let quote = String(input.text[segment]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !quote.isEmpty else { continue }
            // The repeat words leave the text first, so "100/month" reads as an amount and the name stays clean.
            let (repeated, repeatRule) = withoutRepeat(quote)
            // A balance that a bank message states after the amount is not a record, so the passage ends before it.
            let balance = balanceStart(in: repeated)
            let values = balance.map { String(repeated[..<$0]) } ?? repeated
            let dates = dates(in: values, today: input.today, reading: reading)
            let amounts = amounts(in: values, excluding: dates.map(\.range), reading: reading)
            guard !amounts.isEmpty else {
                if balance == nil, quote.contains(where: \.isLetter) { notUnderstood.append(quote) }
                continue
            }
            let name = cleanName(values, removing: amounts.map(\.range) + dates.map(\.range))
            let single = amounts.count == 1 ? amounts[0] : nil
            let assumed = repeatRule == .yearly && dates.isEmpty
            let date =
                dates.first?.date
                ?? (assumed ? (try? FinancialDate(year: input.today.year, month: 12, day: 31)) : nil) ?? input.today
            var issues: [NativeCaptureIssue] = amounts.count > 1 ? [.severalAmounts] : []
            if repeatRule != nil { issues.append(.repeats) } else if date > input.today { issues.append(.futureDate) }
            if assumed { issues.append(.assumedDate) }
            items.append(
                .init(
                    kind: isIncome(quote) ? .income : .expense, name: name, amount: single?.value,
                    currencyCode: single?.currencyCode, date: date, quote: quote,
                    categoryHint: categoryHint(quote, names: input.categoryNames), repeatRule: repeatRule,
                    issues: issues))
        }
        return .init(items: items, notUnderstood: notUnderstood)
    }

    /// The first repeat wording of a passage, and the passage with that wording blanked.
    static func withoutRepeat(_ quote: String) -> (text: String, rule: NativeCaptureRepeat?) {
        let patterns: [(String, NativeCaptureRepeat)] = [
            ("regularly|from time to time|every few weeks|регулярно|время от времени", .unclear),
            // "a month ago" is a time, not a repeat.
            (
                "each month|every month|monthly|a month(?!\\s+ago)|per month|ежемесячно|каждый месяц|раз в месяц"
                    + "|в месяц", .monthly
            ),
            ("every week|each week|weekly|каждую неделю|еженедельно", .weekly),
            ("every year|each year|yearly|annually|ежегодно|каждый год", .yearly),
        ]
        for (words, rule) in patterns {
            let slash = rule == .monthly ? #"|/\s*month(?!\p{L})"# : ""
            let pattern = #"(?<!\p{L})(?:"# + words + #")(?!\p{L})"# + slash
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
                let match = regex.firstMatch(in: quote, range: NSRange(quote.startIndex..., in: quote)),
                let range = Range(match.range, in: quote)
            else { continue }
            return (quote.replacingCharacters(in: range, with: " "), rule)
        }
        return (quote, nil)
    }

    static func segments(of text: String) -> [Range<String.Index>] {
        // A comma between a day and a year is inside a date, as in "Nov 17, 2026".
        let inDate = #"(?!(?<=\p{L}\.?\s{1,2}\d{1,2},)\s+(?:19|20)\d{2}(?!\d))"#
        let pattern = #"\n|;|,(?=\s)"# + inDate + #"|(?<=\s)(?:and|then|plus|и|потом|плюс)(?=\s)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return [text.startIndex..<text.endIndex]
        }
        var result: [Range<String.Index>] = []
        var start = text.startIndex
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text) else { continue }
            result.append(start..<range.lowerBound)
            start = range.upperBound
        }
        result.append(start..<text.endIndex)
        return result
    }

    // MARK: - Documents (Receipt or photo, File import)

    static func parseDocument(_ input: NativeCaptureInput) -> NativeCaptureResult {
        let reading = Reading(input)
        func found(_ line: String) -> [AmountMatch] {
            amounts(in: line, excluding: dateCandidates(in: line, reading: reading).map(\.range), reading: reading)
        }
        let lines = input.text.split(whereSeparator: \.isNewline).map {
            String($0).trimmingCharacters(in: .whitespaces)
        }.filter { !$0.isEmpty }
        var totals: [(line: String, amount: AmountMatch)] = []
        for (index, line) in lines.enumerated() where containsTotalWord(line) {
            if let last = found(line).last {
                totals.append((line, last))
            } else if lines.indices.contains(index + 1) {
                let next = lines[index + 1]
                if let last = found(next).last {
                    totals.append((line + " " + next, last))
                }
            }
        }
        var issues: [NativeCaptureIssue] = []
        let distinct = Set(totals.map(\.amount.value))
        var chosen: (line: String, amount: AmountMatch)?
        if distinct.count == 1 {
            chosen = totals.last
        } else if distinct.count > 1 {
            chosen = totals.max { $0.amount.value < $1.amount.value }
            issues.append(.severalAmounts)
        } else {
            let all = lines.flatMap { line in found(line).map { (line, $0) } }
            if all.count == 1 { chosen = all[0] } else { issues.append(.missingAmount) }
        }
        let date = dates(in: input.text, today: input.today, reading: reading).first?.date
        if let date {
            if date > input.today { issues.append(.futureDate) }
        } else {
            issues.append(.missingDate)
        }
        if isInvoice(input.text) { issues.append(.invoice) }
        let merchant = lines.first { line in
            line.filter(\.isLetter).count >= 2 && !containsTotalWord(line)
                && found(line).isEmpty && dateCandidates(in: line, reading: reading).isEmpty
        }
        let name = String((merchant ?? input.documentName ?? "").prefix(60))
        let quote = chosen?.line ?? lines.prefix(3).joined(separator: " ")
        let item = NativeCaptureItem(
            name: name, amount: issues.contains(.missingAmount) ? nil : chosen?.amount.value,
            currencyCode: chosen?.amount.currencyCode, date: date, quote: String(quote.prefix(200)),
            categoryHint: categoryHint(input.text, names: input.categoryNames), issues: issues)
        return .init(items: [item])
    }

    static func containsTotalWord(_ line: String) -> Bool {
        matches(
            #"(?<!\p{L})(total|grand total|amount due|balance due|to pay|sum|итого?|к оплате|всего|сумма)(?!\p{L})"#,
            in: line)
    }

    private static func isInvoice(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(invoice|bill|due date|amount due|pay by|сч[её]т|оплатить до|к оплате)(?!\p{L})"#,
            in: text)
    }

    /// Where the first word that names a balance starts, or nil.
    static func balanceStart(in text: String) -> String.Index? {
        let pattern = #"(?<!\p{L})(balance|available|остаток|баланс|доступно)(?!\p{L})"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
            let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return Range(match.range, in: text)?.lowerBound
    }

    /// Words that say the money came in. A refund is one of them: a captured item is an expense or an income, and
    /// a refund adds to the account.
    static func isIncome(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(salary|income|paycheck|received|got paid|bonus|refund|refunded|"#
                + #"зарплат\p{L}*|доход\p{L}*|получил\p{L}*|аванс|преми\p{L}*|возврат\p{L}*)(?!\p{L})"#,
            in: text)
    }

    static func categoryHint(_ text: String, names: [String]) -> String? {
        let lowered = text.lowercased()
        return names.first { name in
            let key = name.lowercased()
            guard !key.isEmpty, let range = lowered.range(of: key) else { return false }
            let before = range.lowerBound == lowered.startIndex ? nil : lowered[lowered.index(before: range.lowerBound)]
            let after = range.upperBound == lowered.endIndex ? nil : lowered[range.upperBound]
            return before?.isLetter != true && after?.isLetter != true
        }
    }

}

extension NativeCaptureParser {
    // MARK: - Amounts

    static func amounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        // The atomic group keeps "12.5%" and "4.50/kg" from backtracking into a shorter amount.
        // A space joins groups only after one to three digits, so "2026 500" is two numbers. A card mask such as
        // "*1234" is not a number. A colon stands before a number only after a total word, as in "Total:500"; after
        // another word it marks a code or a reference. Three capital letters can join the number, as in "USD100".
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let afterTotal = #"(?<=(?i:total|sum|due|to pay|итог|итого|всего|сумма|к оплате):)"#
        let before = #"(?:(?<![\p{L}\d.,:/*•])|(?<=\p{Lu}{3})|"# + afterTotal + ")"
        let pattern = before + #"(?>"# + integer + #"(?:[.,]\d+)*)(?![\d:/%])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var result: [AmountMatch] = []
        // The places in `result` of the numbers that stand before "pounds" and a product.
        var weights: [Int] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                let canonical = canonicalNumber(String(text[range]), decimalSeparator: reading.decimalSeparator),
                let value = try? ExactDecimal(canonical)
            else { continue }
            if isWeight(after: range.upperBound, in: text) { continue }
            let suffix = currencyAfter(range.upperBound, in: text, home: reading.homeCurrency)
            if suffix == nil, let next = text[range.upperBound...].first, next.isLetter { continue }
            let prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
            // Letters that join the number and are not a currency code make a reference such as "ABC123".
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
        // "2 pounds cheese 5.40": next to a price the number before the unit is a quantity. A price has a currency
        // or a decimal part; a bare count, as in "25 pounds taxi for 2 people", is not one. Alone the number is the
        // amount of the passage, and two such numbers stay two amounts.
        let hasPrice = result.indices.contains { index in
            !weights.contains(index)
                && (result[index].currencyCode != nil || text[result[index].range].contains { $0 == "." || $0 == "," })
        }
        if hasPrice { result = result.indices.filter { !weights.contains($0) }.map { result[$0] } }
        return result
    }

    /// Reads one localized number token as an exact canonical decimal string, or nil when the token is ambiguous.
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
            // "4,500" is 4.5 where the comma is the decimal separator and 4500 elsewhere.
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
    /// ISO codes that are also English words on a receipt or in a message: "ALL 12.00", "TOP 100", "2 CUP".
    private static let wordCodes: Set<String> = ["ALL", "TOP", "CUP", "PEN", "MOP", "COP", "BAM", "MAD", "SOS", "BOB"]

    /// An upper-case ISO code. A code that is also an English word counts only as the currency of the person's
    /// region; elsewhere the amount keeps no currency and the review card asks for the account currency.
    private static func isCode(_ word: String, home: String?) -> Bool {
        word == word.uppercased() && isoCodes.contains(word) && (!wordCodes.contains(word) || word == home)
    }

    /// "2 pounds of cheese" is a weight, so the number before it is a quantity and not an amount.
    private static func isWeight(after index: String.Index, in text: String) -> Bool {
        matches(#"^[ \u00A0]?pounds?\s+of(?!\p{L})"#, in: String(text[index...].prefix(16)))
    }

    /// "2 pounds cheese": the unit stands directly before a word that is not a function word. Such a number is a
    /// weight only when the passage also has a price.
    private static func isProductWeight(after index: String.Index, in text: String) -> Bool {
        let words = #"of|for|on|at|in|to|from|per|each|and|or|a|an|the|by|with"#
        return matches(
            #"^[ \u00A0]?pounds?[ \u00A0]+(?!(?:"# + words + #")(?!\p{L}))\p{L}"#,
            in: String(text[index...].prefix(24)))
    }

    /// A known symbol, another currency symbol (an unknown currency), or an upper-case ISO code before the number.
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

extension NativeCaptureParser {
    // MARK: - Names

    static func cleanName(_ text: String, removing ranges: [Range<String.Index>]) -> String {
        var value = ""
        var cursor = text.startIndex
        for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) where range.lowerBound >= cursor {
            value += text[cursor..<range.lowerBound] + " "
            cursor = range.upperBound
        }
        value += text[cursor...]
        let filler =
            #"(?<!\p{L})(for|on|at|spent|paid|pay|bought|cost|costs|about|"#
            + #"за|на|потратил\p{L}?|заплатил\p{L}?|купил\p{L}?|стоил\p{L}?|около)(?!\p{L})"#
        if let regex = try? NSRegularExpression(pattern: filler, options: [.caseInsensitive]) {
            value = regex.stringByReplacingMatches(
                in: value, range: NSRange(value.startIndex..., in: value), withTemplate: " ")
        }
        let words = value.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return words.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces).union(.symbols))
    }

    static func matches(_ pattern: String, in text: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return false }
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }
}

/// The on-device interpreter without a model. It sends nothing.
public struct NativeCaptureRulesExtractor: NativeCaptureExtractor {
    public init() {}
    public func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
        try Task.checkCancellation()
        return NativeCaptureParser.parse(input)
    }
}
