import Foundation
public import VeyrandiCore

extension NativeImportSettings {
    public static func suggested(
        for file: NativeImportFile, sheet: Int = 0, target: EntityID<AccountUnit>? = nil
    ) -> Self {
        let index = file.table.sheets.indices.contains(sheet) ? sheet : 0
        let table = file.table.sheets[index]
        let hints = file.table.hints
        let columns = hints.fieldColumns.isEmpty ? guessColumns(table.headers) : hints.fieldColumns
        let dates = columns[.date].map(table.column) ?? []
        let amounts = columns[.amount].map(table.column) ?? []
        let fitting = hints.dateFormat == nil ? NativeImportValues.dateFormats(for: dates) : []
        let spending = isSpending(columns[.amount], amounts: amounts)
        var settings = Self(
            sheet: index, columns: columns,
            dateFormat: hints.dateFormat ?? fitting.first ?? "yyyy-MM-dd",
            decimalSeparator: hints.decimalSeparator ?? NativeImportValues.decimalSeparator(for: amounts),
            expenseSign: hints.expenseSign ?? (spending ? .positive : .negative), target: target)
        let readings = fitting.map { format in
            let formatter = NativeImportValues.formatter(format)
            return dates.map { NativeImportValues.date($0, formatter: formatter) }
        }
        settings.ambiguousDateFormats = Set(readings).count > 1 ? fitting : []
        settings.encoding = file.table.encoding
        return settings
    }

    private static func isSpending(_ header: String?, amounts: [String]) -> Bool {
        guard let header else { return false }
        guard NativeTableHeaders.spending.contains(NativeTableHeaders.heading(header)) else { return false }
        let values = amounts.map(NativeImportValues.plainAmount).filter { $0.contains(where: "123456789".contains) }
        let negative = values.filter { $0.contains(where: "-−(".contains) }
        return negative.count * 2 <= values.count
    }

    static func guessColumns(_ headers: [String]) -> [NativeImportTarget: String] {
        var result: [NativeImportTarget: String] = [:]
        var used: Set<String> = []
        if let joined = NativeTableHeaders.joined(in: headers) {
            result[.amount] = joined
            used.insert(joined)
        }
        let german = headers.map(NativeImportValues.key).contains { $0.contains("buchung") || $0.contains("betrag") }
        for exact in [true, false] {
            for (target, words) in NativeTableHeaders.keys where result[target] == nil {
                let match = headers.first { header in
                    let key = NativeImportValues.key(header).trimmingCharacters(in: NativeTableHeaders.headerMarks)
                    let otherParty = exact && key == "kontonummer"
                    return !used.contains(header) && !(german && (key == "valuta" || otherParty))
                        && words.contains { exact ? isWhole($0, heading: key) : isPart($0, of: key, for: target) }
                }
                if let match {
                    result[target] = match
                    used.insert(match)
                }
            }
        }
        return result
    }

    private static func isWhole(_ word: String, heading: String) -> Bool {
        if heading == word { return true }
        guard word.first.map(NativeEastAsianText.isUnspaced) == true else { return false }
        return heading.replacing(#/\s*[(（][^)）]*[)）]$/#, with: "") == word
    }

    private static func isPart(_ word: String, of heading: String, for target: NativeImportTarget) -> Bool {
        guard word.first.map(NativeEastAsianText.isUnspaced) != true, word != "valuta" else { return false }
        let parts = heading.split { !$0.isLetter }.map(String.init)
        let dates = ["date", "fecha", "data", "تاريخ"]
        let dated = heading.contains("datum") || heading.contains("tanggal")
        if target != .date, dated || parts.contains(where: dates.contains) {
            return false
        }
        let wholeWords = [
            "nom", "jour", "data", "conta", "grup", "rekening", "ut", "inn", "ud", "ind", "dato", "tili", "nimi",
        ]
        return wholeWords.contains(word)
            ? parts.contains(word) : heading.contains(word)
    }
}
