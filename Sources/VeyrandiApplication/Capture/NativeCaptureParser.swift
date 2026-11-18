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

        /// Heard marks of a live transcript, before the input language is applied.
        static let voice = Self(decimalSeparator: nil, monthFirst: false, spaceGroups: false)

        init(decimalSeparator: Character?, monthFirst: Bool, spaceGroups: Bool) {
            self.decimalSeparator = decimalSeparator; self.monthFirst = monthFirst; self.spaceGroups = spaceGroups
        }

        init(_ input: NativeCaptureInput) {
            let locale = Locale(identifier: input.localeIdentifier)
            self.init(
                decimalSeparator: locale.decimalSeparator?.first, monthFirst: locale.region == .unitedStates,
                spaceGroups: input.source != .voice)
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
            // A balance that a bank message states after the amount is not a record.
            guard !quote.isEmpty, !isBalance(quote) else { continue }
            // The repeat words leave the text first, so "100/month" reads as an amount and the name stays clean.
            let (values, repeatRule) = withoutRepeat(quote)
            let dates = dates(in: values, today: input.today, reading: reading)
            let amounts = amounts(in: values, excluding: dates.map(\.range), reading: reading)
            guard !amounts.isEmpty else {
                if quote.contains(where: \.isLetter) { notUnderstood.append(quote) }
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
        // A comma before a year is inside a date, as in "Nov 17, 2026".
        let pattern = #"\n|;|,(?=\s)(?!\s+(?:19|20)\d{2}(?!\d))|(?<=\s)(?:and|then|plus|и|потом|плюс)(?=\s)"#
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
            #"(?<!\p{L})(total|grand total|amount due|balance due|to pay|sum|итого|к оплате|всего|сумма)(?!\p{L})"#,
            in: line)
    }

    private static func isInvoice(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(invoice|bill|due date|amount due|pay by|сч[её]т|оплатить до|к оплате)(?!\p{L})"#,
            in: text)
    }

    /// The words that name a balance, not a payment.
    static func isBalance(_ text: String) -> Bool {
        matches(#"(?<!\p{L})(balance|available|остаток|баланс|доступно)(?!\p{L})"#, in: text)
    }

    static func isIncome(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(salary|income|paycheck|received|got paid|bonus|"#
                + #"зарплат\p{L}*|доход\p{L}*|получил\p{L}*|аванс|преми\p{L}*)(?!\p{L})"#,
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
        // "*1234" is not a number.
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let pattern = #"(?<![\p{L}\d.,:/*•])(?>"# + integer + #"(?:[.,]\d+)*)(?![\d:/%])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var result: [AmountMatch] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                let canonical = canonicalNumber(String(text[range]), decimalSeparator: reading.decimalSeparator),
                let value = try? ExactDecimal(canonical)
            else { continue }
            let suffix = currencyAfter(range.upperBound, in: text)
            if suffix == nil, let next = text[range.upperBound...].first, next.isLetter { continue }
            let prefix = currencyBefore(range.lowerBound, in: text)
            let lower = prefix?.start ?? range.lowerBound
            let upper = suffix?.end ?? range.upperBound
            result.append(.init(range: lower..<upper, value: value, currencyCode: prefix?.code ?? suffix?.code))
        }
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

    /// A known symbol, another currency symbol (an unknown currency), or an upper-case ISO code before the number.
    private static func currencyBefore(
        _ index: String.Index, in text: String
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
        guard code == code.uppercased(), isoCodes.contains(code) else { return nil }
        return (start, code)
    }

    private static func currencyAfter(_ index: String.Index, in text: String) -> (end: String.Index, code: String)? {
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
        } else if word.count == 3, String(word) == word.uppercased(), isoCodes.contains(String(word)) {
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
    // MARK: - Dates

    static func dates(in text: String, today: FinancialDate, reading: Reading) -> [DateMatch] {
        dateCandidates(in: text, reading: reading).compactMap { candidate in
            guard let date = candidate.resolve(today) else { return nil }
            return .init(range: candidate.range, date: date)
        }
    }

    struct DateCandidate {
        let range: Range<String.Index>
        let resolve: (FinancialDate) -> FinancialDate?
    }

    static func dateCandidates(in text: String, reading: Reading) -> [DateCandidate] {
        var result: [DateCandidate] = []
        func add(_ pattern: String, _ make: @escaping ([String], FinancialDate) -> FinancialDate?) {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return }
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let range = Range(match.range, in: text),
                    !result.contains(where: { $0.range.overlaps(range) })
                else { continue }
                let groups = (0..<match.numberOfRanges).map { index -> String in
                    Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
                }
                result.append(.init(range: range) { make(groups, $0) })
            }
        }
        add(#"(?<!\d)(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)"#) { parts, _ in
            day(parts[1], parts[2], parts[3])
        }
        add(#"(?<![\d.])(\d{1,2})\.(\d{1,2})\.(\d{4}|\d{2})(?![\d.])"#) { parts, _ in
            day(parts[3].count == 2 ? "20" + parts[3] : parts[3], parts[2], parts[1])
        }
        let monthFirst = reading.monthFirst
        add(#"(?<![\d/])(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})(?![\d/])"#) { parts, _ in
            let year = parts[3].count == 2 ? "20" + parts[3] : parts[3]
            return monthFirst ? day(year, parts[1], parts[2]) : day(year, parts[2], parts[1])
        }
        // The year is a recent one, so "12 мая 1500" keeps 1500 as an amount.
        add(#"(?<!\d)(\d{1,2})\s+(\p{L}{3,9})\.?,?\s+((?:19|20)\d{2})(?!\d)"#) { parts, _ in
            month(parts[2]).flatMap { day(parts[3], String($0), parts[1]) }
        }
        add(#"(?<!\p{L})(\p{L}{3,9})\.?\s+(\d{1,2}),?\s+((?:19|20)\d{2})(?!\d)"#) { parts, _ in
            month(parts[1]).flatMap { day(parts[3], String($0), parts[2]) }
        }
        add(#"(?<!\p{L})(today|сегодня)(?!\p{L})"#) { _, today in today }
        add(#"(?<!\p{L})(day before yesterday|позавчера)(?!\p{L})"#) { _, today in try? today.adding(days: -2) }
        add(#"(?<!\p{L})(yesterday|вчера)(?!\p{L})"#) { _, today in try? today.adding(days: -1) }
        add(#"(?<!\p{L})(tomorrow|завтра)(?!\p{L})"#) { _, today in try? today.adding(days: 1) }
        // A candidate that names no real day, such as 31.02.2026 or "12 units 2026", is not a date.
        let reference = try? FinancialDate(year: 2001, month: 1, day: 1)
        return result.filter { candidate in reference.map { candidate.resolve($0) != nil } ?? true }
            .sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    private static func day(_ year: String, _ month: String, _ day: String) -> FinancialDate? {
        guard let year = Int(year), let month = Int(month), let day = Int(day) else { return nil }
        return try? FinancialDate(year: year, month: month, day: day)
    }

    /// A month name or its start: `nov`, `sept`, `november`, `ноя`, `ноября`. A word that only begins like a month,
    /// such as `market` or `маркера`, is not one.
    private static func month(_ word: String) -> Int? {
        let english = [
            "january", "february", "march", "april", "may", "june", "july", "august", "september", "october",
            "november", "december",
        ]
        let russian = [
            "январ", "феврал", "март", "апрел", "май", "июн", "июл", "август", "сентябр", "октябр", "ноябр", "декабр",
        ]
        let lowered = word.lowercased()
        guard lowered.count >= 3 else { return nil }
        if ["мая", "мае"].contains(lowered) { return 5 }
        if let index = english.firstIndex(where: { $0.hasPrefix(lowered) }) { return index + 1 }
        return russian.indices.first { index in
            let stem = russian[index]
            return stem.hasPrefix(lowered) || (lowered.hasPrefix(stem) && lowered.count <= stem.count + 2)
        }.map { $0 + 1 }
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
