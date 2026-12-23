import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func statementRows(_ input: NativeCaptureInput) -> NativeCaptureResult? {
        let reading = Reading(input)
        let lines = input.text.split(whereSeparator: \.isNewline).map {
            String($0).trimmingCharacters(in: .whitespaces)
        }
        var items: [NativeCaptureItem] = []
        var notUnderstood: [String] = []
        var rows = 0
        var datedRows: [String] = []
        let photo = input.source == .receipt
        let named = namesStatement(input.text)
        let headings = photo ? dayHeadings(lines, today: input.today, reading: reading) : [:]
        var heading: FinancialDate?
        for (index, line) in lines.enumerated() where !line.isEmpty {
            if let day = headings[index] { heading = day; continue }
            let found = dates(in: line, today: input.today, reading: reading)
            let amounts = amounts(in: line, excluding: found.map(\.range), reading: reading)
            let name = cleanName(line, removing: amounts.map(\.range) + found.map(\.range))
            let date = found.first?.date ?? heading
            let summary = containsTotalWord(line) || containsBalanceWord(line)
            let rest = cleanName(line, removing: found.map(\.range))
            let hasCents = showsCents(rest)
            let priced = hasCents || amounts.contains { $0.currencyCode != nil }
            let isRow = (date != nil || !headings.isEmpty) && (priced || ((!photo || named) && !amounts.isEmpty))
            guard !summary, amounts.count == 1 || (amounts.count > 1 && date != nil), name.contains(where: \.isLetter)
            else {
                let hasLetters = name.contains(where: \.isLetter)
                let dated =
                    !headings.isEmpty && hasCents || !found.isEmpty && rest.contains { $0.isLetter || $0.isNumber }
                guard dated || (priced && hasLetters), !(hasLetters && onlyHeadingWords(name)) else { continue }
                notUnderstood.append(line)
                if isRow { rows += 1; datedRows.append(line) }
                continue
            }
            let single = amounts.count == 1 ? amounts[0] : nil
            var issues: [NativeCaptureIssue] = single == nil ? [.severalAmounts] : []
            if let date { if date > input.today { issues.append(.futureDate) } } else { issues.append(.missingDate) }
            let credited = single.map { line[..<$0.range.lowerBound].last == "+" }
            if isRow { rows += 1; datedRows.append(line) }
            items.append(
                .init(
                    kind: credited == true || isIncome(line) ? .income : .expense, name: name, amount: single?.value,
                    currencyCode: single?.currencyCode, date: date, quote: String(line.prefix(200)),
                    categoryHint: categoryHint(line, names: input.categoryNames), issues: issues))
        }
        guard rows >= 2 else { return nil }
        guard photo, !named, let bill = bill(input, lines: lines, hasDays: !headings.isEmpty, reading: reading) else {
            return .init(items: items, notUnderstood: notUnderstood)
        }
        return .init(items: bill, notUnderstood: addsUp(items, to: bill.first?.amount) ? [] : datedRows)
    }

    private static func dayHeadings(
        _ lines: [String], today: FinancialDate, reading: Reading
    ) -> [Int: FinancialDate?] {
        let weekday =
            #"(?<!\p{L})(mon|tues?|wed(nes)?|thu(rs)?|fri|sat(ur)?|sun)(day)?(?!\p{L})|"#
            + #"(?<!\p{L})(пн|вт|ср|чт|пт|сб|вс|понедельник|вторник|среда|четверг|пятница|"#
            + #"суббота|воскресенье)(?!\p{L})|"#
            + #"(?<!\p{L})(mo|di|mi|do|fr|sa|so|montag|dienstag|mittwoch|donnerstag|freitag|samstag|"#
            + #"sonnabend|sonntag)(?!\p{L})"#
        var headings: [Int: FinancialDate?] = [:]
        for (index, line) in lines.enumerated() {
            let whole = dates(in: line, today: today, reading: reading).isEmpty ? line + " \(today.year)" : line
            let found = dates(in: whole, today: today, reading: reading)
            guard found.count == 1 else { continue }
            let name = cleanName(whole, removing: found.map(\.range))
            let rest = regex(weekday, caseInsensitive: true).stringByReplacingMatches(
                in: name, range: NSRange(name.startIndex..., in: name), withTemplate: "")
            guard !rest.contains(where: { $0.isLetter || $0.isNumber }) else { continue }
            let date = found[0].date
            let lastYear = FinancialDate(checkedYear: date.year - 1, month: date.month, day: date.day)
            headings[index] = whole != line && date > today ? lastYear : date
        }
        guard let first = headings.keys.min(), let last = headings.keys.max(), Set(headings.values).count > 1
        else { return [:] }
        func hasRow(_ lines: ArraySlice<String>) -> Bool {
            lines.contains { isPricedRow($0, today: today, reading: reading) }
        }
        let daysComeFirst = !hasRow(lines[..<first]) && hasRow(lines[last...])
        return daysComeFirst ? headings : headings.mapValues { _ in nil }
    }

    private static func isPricedRow(_ line: String, today: FinancialDate, reading: Reading) -> Bool {
        let found = dates(in: line, today: today, reading: reading).map(\.range)
        let amounts = amounts(in: line, excluding: found, reading: reading)
        let rest = cleanName(line, removing: found)
        let summary =
            #"(?<!\p{L})(spent|available|received|потрачено|доступно|расходы|доходы|"#
            + #"ausgegeben|verfügbar|ausgaben|einnahmen)(?!\p{L})"#
        return (showsCents(rest) || amounts.contains { $0.currencyCode != nil })
            && rest.contains(where: \.isLetter) && !containsTotalWord(line) && !containsBalanceWord(line)
            && !matches(summary, in: line)
    }

    private static func showsCents(_ text: String) -> Bool {
        matches(#"\d[.,]\d{2}(?!\d)"#, in: text)
    }

    private static func namesStatement(_ text: String) -> Bool {
        matches(
            #"(?<!\p{L})(statement|transactions|(opening|closing) balance|account activity|"#
                + #"выписк\p{L}*|операци[ий]|движени\p{L}+ (по|средств)|"#
                + #"(входящий|исходящий) остаток|"#
                + #"kontoauszug|umsätze|umsatzübersicht|(anfangs|end)saldo|"#
                + #"(alter|neuer) (saldo|kontostand))(?!\p{L})"#, in: text)
    }

    private static func bill(
        _ input: NativeCaptureInput, lines: [String], hasDays: Bool, reading: Reading
    ) -> [NativeCaptureItem]? {
        func amount(_ index: Int) -> AmountMatch? {
            guard lines.indices.contains(index),
                dates(in: lines[index], today: input.today, reading: reading).isEmpty
            else { return nil }
            return amounts(in: lines[index], excluding: [], reading: reading).last
        }
        let isBill = lines.indices.contains { index in
            let own = amount(index)
            if containsBalanceWord(lines[index]), own?.value == .zero { return true }
            guard containsTotalWord(lines[index]), own != nil || amount(index + 1) != nil else { return false }
            return !hasDays || onlyHeadingWords(cleanName(lines[index], removing: own.map { [$0.range] } ?? []))
        }
        return isBill ? parseDocument(input).items : nil
    }

    private static func addsUp(_ items: [NativeCaptureItem], to total: ExactDecimal?) -> Bool {
        guard let total = total?.decimalValue else { return false }
        func sum(_ items: [NativeCaptureItem]) -> Decimal {
            items.reduce(Decimal.zero) { $0 + ($1.amount?.decimalValue ?? 0) }
        }
        return sum(items) == total || sum(items.filter { $0.date != nil }) == total
    }

    private static func onlyHeadingWords(_ name: String) -> Bool {
        let words =
            #"(?<!\p{L})(grand|total|amount|due|to|pay|sum|balance|opening|closing|as|of|"#
            + #"brought|carried|forward|at|on|from|for|statement|date|period|printed|"#
            + #"итого?|к|оплате|всего|сумма|остаток|баланс|на|начало|конец|начальный|конечный|"#
            + #"выписка|выписки|дата|период|за|с|по|от|summe|gesamt|gesamtbetrag|betrag|zu|zahlen|saldo|"#
            + #"kontostand|alter|neuer|am|vom|bis|datum|zeitraum|kontoauszug)(?!\p{L})"#
        let rest = regex(words, caseInsensitive: true).stringByReplacingMatches(
            in: name, range: NSRange(name.startIndex..., in: name), withTemplate: "")
        return !rest.contains(where: \.isLetter)
    }

    private static func containsBalanceWord(_ line: String) -> Bool {
        matches(
            #"(?<!\p{L})(balance|opening|closing|остаток|баланс|"#
                + #"saldo|kontostand|anfangssaldo|endsaldo)(?!\p{L})"#, in: line)
    }
}
