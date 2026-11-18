import Foundation

extension NativeCaptureParser {
    /// A statement lists dated rows with one amount each. Two or more dated rows make one draft per row; a row
    /// without a date asks for it, and the balance and total lines are not records. A dated row with two or more
    /// amounts, such as an amount and a running balance, asks for its amount. A plus sign before the amount is
    /// money in. A receipt is always one draft.
    static func statementRows(_ input: NativeCaptureInput) -> NativeCaptureResult? {
        let reading = Reading(input)
        let lines = input.text.split(whereSeparator: \.isNewline).map {
            String($0).trimmingCharacters(in: .whitespaces)
        }
        var items: [NativeCaptureItem] = []
        for line in lines where !containsTotalWord(line) && !containsBalanceWord(line) {
            let found = dates(in: line, today: input.today, reading: reading)
            let amounts = amounts(in: line, excluding: found.map(\.range), reading: reading)
            let name = cleanName(line, removing: amounts.map(\.range) + found.map(\.range))
            let date = found.first?.date
            guard amounts.count == 1 || (amounts.count > 1 && date != nil), name.contains(where: \.isLetter)
            else { continue }
            let single = amounts.count == 1 ? amounts[0] : nil
            var issues: [NativeCaptureIssue] = single == nil ? [.severalAmounts] : []
            if let date { if date > input.today { issues.append(.futureDate) } } else { issues.append(.missingDate) }
            let credited = single.map { $0.range.lowerBound > line.startIndex && line[..<$0.range.lowerBound].last == "+" }
            items.append(
                .init(
                    kind: credited == true || isIncome(line) ? .income : .expense, name: name, amount: single?.value,
                    currencyCode: single?.currencyCode, date: date, quote: String(line.prefix(200)),
                    categoryHint: categoryHint(line, names: input.categoryNames), issues: issues))
        }
        return items.filter { $0.date != nil }.count >= 2 ? .init(items: items) : nil
    }

    private static func containsBalanceWord(_ line: String) -> Bool {
        matches(#"(?<!\p{L})(balance|opening|closing|остаток|баланс)(?!\p{L})"#, in: line)
    }
}
