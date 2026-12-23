import Foundation
public import VeyrandiCore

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

    struct Reading: Sendable {
        let decimalSeparator: Character?
        let monthFirst: Bool
        let spaceGroups: Bool
        let homeCurrency: String?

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

    public static let unknownCurrencyCode = "XXX"

    public static func parse(_ input: NativeCaptureInput) -> NativeCaptureResult {
        switch input.source {
        case .text, .voice: parseSentences(input)
        case .receipt, .document: statementRows(input) ?? parseDocument(input)
        }
    }

    public static func heardRanges(in text: String) -> [Range<String.Index>] {
        let dateRanges = dateCandidates(in: text, reading: .voice).map(\.range)
        let amountRanges = amounts(in: text, excluding: dateRanges, reading: .voice).map(\.range)
        return (dateRanges + amountRanges).sorted { $0.lowerBound < $1.lowerBound }
    }

    public static func heardAmountCount(in text: String) -> Int {
        amounts(in: text, excluding: dateCandidates(in: text, reading: .voice).map(\.range), reading: .voice).count
    }

    static func parseSentences(_ input: NativeCaptureInput) -> NativeCaptureResult {
        let reading = Reading(input)
        var items: [NativeCaptureItem] = []
        var notUnderstood: [String] = []
        for segment in segments(of: input.text) {
            let quote = String(input.text[segment]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !quote.isEmpty else { continue }
            let (repeated, repeatRule) = withoutRepeat(quote)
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
                ?? (assumed ? (FinancialDate(checkedYear: input.today.year, month: 12, day: 31)) : nil) ?? input.today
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

    static func withoutRepeat(_ quote: String) -> (text: String, rule: NativeCaptureRepeat?) {
        let patterns: [(String, NativeCaptureRepeat)] = [
            (
                "regularly|from time to time|every few weeks|регулярно|время от времени|정기적으로|가끔|때때로|"
                    + "(?:\\d+|두|세|네) ?(?:주|달|개월|년|일)마다|\\d{1,2}월마다", .unclear
            ),
            (
                "each month|every month|monthly|a month(?!\\s+ago)|per month|ежемесячно|каждый месяц|раз в месяц"
                    + "|в месяц|매달|매월|달마다|월마다|한 ?달에 한 ?번", .monthly
            ),
            ("every week|each week|weekly|каждую неделю|еженедельно|매주|주마다", .weekly),
            ("every year|each year|yearly|annually|ежегодно|каждый год|매년|해마다", .yearly),
        ]
        for (words, rule) in patterns {
            let slash = rule == .monthly ? #"|/\s*month(?!\p{L})"# : ""
            let pattern = #"(?<!\p{L})(?:"# + words + #")(?!\p{L})"# + slash
            guard
                let match = regex(pattern, caseInsensitive: true).firstMatch(
                    in: quote, range: NSRange(quote.startIndex..., in: quote)),
                let range = Range(match.range, in: quote)
            else { continue }
            return (quote.replacingCharacters(in: range, with: " "), rule)
        }
        return (quote, nil)
    }

    static func segments(of text: String) -> [Range<String.Index>] {
        let inDate = #"(?!(?<=\p{L}\.?\s{1,2}\d{1,2},)\s+(?:19|20)\d{2}(?!\d))"#
        let pattern = #"\n|;|,(?=\s)"# + inDate + #"|(?<=\s)(?:and|then|plus|и|потом|плюс|그리고)(?=\s)"#
        let regex = regex(pattern, caseInsensitive: true)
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

}

extension NativeCaptureParser {
    static func containsTotalWord(_ line: String) -> Bool {
        matches(
            #"(?<!\p{L})(total|grand total|amount due|balance due|to pay|sum|итого?|к оплате|всего|сумма|"#
                + #"(?:총 ?)?합 ?계(?: ?금액)?|총 ?(?:액|금액)|(?:결제|청구|받을) ?금액)(?!\p{L})"#,
            in: line)
    }

    private static func isInvoice(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(invoice|bill|due date|amount due|pay by|сч[её]т|оплатить до|к оплате|"#
                + #"청구서|청구 ?금액|납부 ?기한|납부하실 ?금액)(?!\p{L})"#,
            in: text)
    }

    static func balanceStart(in text: String) -> String.Index? {
        let pattern =
            #"(?<!\p{L})(balance|available|остаток|баланс|доступно|"#
            + #"(?:잔액|잔고|누적|사용 ?가능)(?:은|는|이|가)?)(?!\p{L})"#
        guard
            let match = regex(pattern, caseInsensitive: true).firstMatch(
                in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return Range(match.range, in: text)?.lowerBound
    }

    static func isIncome(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(salary|income|paycheck|received|got paid|bonus|refund|refunded|"#
                + #"зарплат\p{L}*|доход\p{L}*|получил\p{L}*|аванс|преми\p{L}*|возврат\p{L}*|"#
                + #"(?:월급|급여|수입|입금|환불|보너스|상여금)(?:이|은|는|을|를|도)?(?:됨|됐\p{L}*|되었\p{L}*|받\p{L}*|들어\p{L}*)?|"#
                + #"용돈(?:을)? ?받\p{L}*)(?!\p{L})"#,
            in: text)
    }

    static func categoryHint(_ text: String, names: [String]) -> String? {
        let lowered = text.lowercased()
        return names.first { name in
            let key = name.lowercased()
            guard !key.isEmpty, let range = lowered.range(of: key) else { return false }
            let before = range.lowerBound == lowered.startIndex ? nil : lowered[lowered.index(before: range.lowerBound)]
            let after = range.upperBound == lowered.endIndex ? nil : lowered[range.upperBound]
            let ending = String(lowered[range.upperBound...].prefix { $0.isLetter })
            guard before?.isLetter != true else { return false }
            return after?.isLetter != true || key.count > 1 && matches("^(?:\(koreanParticles))$", in: ending)
        }
    }
}

extension NativeCaptureParser {
    static let koreanParticles =
        "이었습니다|이었어요|이었다|였어요|였다|이에요|예요|이요|이야|입니다|이랑|하고|이고|이며|인데|이나|밖에|짜리|어치|"
        + "에는|에서|으로|부터|까지|동안|정도|은|는|이|가|을|를|의|에|로|도|만|씩|쯤|와|과|랑|요"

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
            + #"за|на|потратил\p{L}?|заплатил\p{L}?|купил\p{L}?|стоил\p{L}?|около|"#
            + #"썼어요?|썼다|썼습니다|샀어요?|샀다|샀습니다|냈어요?|냈다|냈습니다|"#
            + #"(?:결제|지출)(?:했어요?|했다|했습니다)?|정도|쯤)(?!\p{L})"#
            + #"|(?<=\p{sc=Hangul}{2})(?:에서|에|를|(?<!마|가|노)을)(?!\p{L})"#
        value = regex(filler, caseInsensitive: true).stringByReplacingMatches(
            in: value, range: NSRange(value.startIndex..., in: value), withTemplate: " ")
        let words = value.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return words.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces).union(.symbols))
    }

    static func matches(_ pattern: String, in text: String) -> Bool {
        regex(pattern, caseInsensitive: true).firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    static func regex(_ pattern: String, caseInsensitive: Bool = false) -> NSRegularExpression {
        do {
            return try NSRegularExpression(pattern: pattern, options: caseInsensitive ? [.caseInsensitive] : [])
        } catch {
            preconditionFailure("capture pattern: \(error)")
        }
    }
}

public struct NativeCaptureRulesExtractor: NativeCaptureExtractor {
    public init() {}
    public func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
        try Task.checkCancellation()
        return NativeCaptureParser.parse(input)
    }
}
