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
        let language: String?

        static let voice = Self(decimalSeparator: nil, monthFirst: false, spaceGroups: false)

        init(
            decimalSeparator: Character?, monthFirst: Bool, spaceGroups: Bool, homeCurrency: String? = nil,
            language: String? = nil
        ) {
            self.decimalSeparator = decimalSeparator; self.monthFirst = monthFirst; self.spaceGroups = spaceGroups
            self.homeCurrency = homeCurrency; self.language = language
        }

        init(_ input: NativeCaptureInput) {
            let locale = Locale(identifier: input.localeIdentifier)
            self.init(
                decimalSeparator: locale.decimalSeparator?.first, monthFirst: locale.region == .unitedStates,
                spaceGroups: input.source != .voice, homeCurrency: locale.currency?.identifier,
                language: locale.language.languageCode?.identifier)
        }
    }

    public static let unknownCurrencyCode = "XXX"

    public static func parse(_ input: NativeCaptureInput) -> NativeCaptureResult {
        var input = input
        input.text = NativeEastAsianText.halfwidth(input.text).precomposedStringWithCanonicalMapping
        return switch input.source {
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
        let figures = NativeEastAsianText.halfwidth(text)
        let dates = dateCandidates(in: figures, reading: .voice).map(\.range)
        return amounts(in: figures, excluding: dates, reading: .voice).count
    }

    static func parseSentences(_ input: NativeCaptureInput) -> NativeCaptureResult {
        let reading = Reading(input)
        var items: [NativeCaptureItem] = []
        var notUnderstood: [String] = []
        for segment in segments(of: input.text, language: reading.language) {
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
            let name = cleanName(
                values, removing: amounts.map(\.range) + dates.map(\.range), language: reading.language)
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
                    kind: isIncome(quote, language: reading.language) ? .income : .expense, name: name,
                    amount: single?.value,
                    currencyCode: single?.currencyCode, date: date, quote: quote,
                    categoryHint: categoryHint(quote, names: input.categoryNames), repeatRule: repeatRule,
                    issues: issues))
        }
        return .init(items: items, notUnderstood: notUnderstood)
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

public struct NativeCaptureRulesExtractor: NativeCaptureExtractor {
    public init() {}
    public func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
        try Task.checkCancellation()
        return NativeCaptureParser.parse(input)
    }
}
