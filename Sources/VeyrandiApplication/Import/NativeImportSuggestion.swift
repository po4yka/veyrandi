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
        var settings = Self(
            sheet: index, columns: columns,
            dateFormat: hints.dateFormat ?? fitting.first ?? "yyyy-MM-dd",
            decimalSeparator: hints.decimalSeparator ?? NativeImportValues.decimalSeparator(for: amounts),
            expenseSign: hints.expenseSign ?? .negative, target: target)
        settings.ambiguousDateFormats = Set(fitting.map { $0.filter(\.isLetter) }).count > 1 ? fitting : []
        settings.encoding = file.table.encoding
        return settings
    }

    static func guessColumns(_ headers: [String]) -> [NativeImportTarget: String] {
        var result: [NativeImportTarget: String] = [:]
        var used: Set<String> = []
        for exact in [true, false] {
            for (target, words) in NativeTableHeaders.words where result[target] == nil {
                let match = headers.first { header in
                    let key = NativeImportValues.key(header).trimmingCharacters(in: .whitespaces)
                    return !used.contains(header)
                        && words.contains { exact ? key == $0 : $0.first?.isUnspacedScript != true && key.contains($0) }
                }
                if let match {
                    result[target] = match
                    used.insert(match)
                }
            }
        }
        return result
    }
}
