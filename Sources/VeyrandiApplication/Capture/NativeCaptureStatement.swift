import Foundation

extension NativeCaptureParser {
    static func statementRows(_ input: NativeCaptureInput) -> NativeCaptureResult? {
        let reading = Reading(input)
        let lines = input.text.split(whereSeparator: \.isNewline).map {
            String($0).trimmingCharacters(in: .whitespaces)
        }
        var items: [NativeCaptureItem] = []
        var notUnderstood: [String] = []
        var rows = 0
        for line in lines where !line.isEmpty {
            let found = dates(in: line, today: input.today, reading: reading)
            let amounts = amounts(in: line, excluding: found.map(\.range), reading: reading)
            let name = cleanName(line, removing: amounts.map(\.range) + found.map(\.range))
            let date = found.first?.date
            let summary = containsTotalWord(line) || containsBalanceWord(line)
            guard !summary, amounts.count == 1 || (amounts.count > 1 && date != nil), name.contains(where: \.isLetter)
            else {
                let rest = cleanName(line, removing: found.map(\.range))
                let hasCents = matches(#"\d[.,]\d{2}(?!\d)"#, in: rest)
                let priced = hasCents || amounts.contains { $0.currencyCode != nil }
                let hasLetters = name.contains(where: \.isLetter)
                let dated = date != nil && rest.contains { $0.isLetter || $0.isNumber }
                guard dated || (priced && hasLetters), !(hasLetters && onlyHeadingWords(name)) else { continue }
                notUnderstood.append(line)
                if date != nil, hasCents || !amounts.isEmpty { rows += 1 }
                continue
            }
            let single = amounts.count == 1 ? amounts[0] : nil
            var issues: [NativeCaptureIssue] = single == nil ? [.severalAmounts] : []
            if let date { if date > input.today { issues.append(.futureDate) } } else { issues.append(.missingDate) }
            let credited = single.map { line[..<$0.range.lowerBound].last == "+" }
            if date != nil { rows += 1 }
            items.append(
                .init(
                    kind: credited == true || isIncome(line) ? .income : .expense, name: name, amount: single?.value,
                    currencyCode: single?.currencyCode, date: date, quote: String(line.prefix(200)),
                    categoryHint: categoryHint(line, names: input.categoryNames), issues: issues))
        }
        return rows >= 2 ? .init(items: items, notUnderstood: notUnderstood) : nil
    }

    private static func onlyHeadingWords(_ name: String) -> Bool {
        let words =
            #"(?<!\p{L})(grand|total|amount|due|to|pay|sum|balance|opening|closing|as|of|"#
            + #"brought|carried|forward|at|on|from|for|statement|date|period|printed|"#
            + #"итого?|к|оплате|всего|сумма|остаток|баланс|на|начало|конец|начальный|конечный|"#
            + #"выписка|выписки|дата|период|за|с|по|от)(?!\p{L})"#
        let rest = regex(words, caseInsensitive: true).stringByReplacingMatches(
            in: name, range: NSRange(name.startIndex..., in: name), withTemplate: "")
        return !rest.contains(where: \.isLetter)
    }

    private static func containsBalanceWord(_ line: String) -> Bool {
        matches(#"(?<!\p{L})(balance|opening|closing|остаток|баланс)(?!\p{L})"#, in: line)
    }
}
