import Foundation
public import VeyrandiCore

/// The first map step proposal. A bank file states its own mapping; a plain table gets columns by header name,
/// and a date format and decimal separator that read every filled cell. The person can change each choice.
extension NativeImportSettings {
    static let headerWords: [(NativeImportTarget, [String])] = [
        (.accountType, ["account type", "тип счета"]),
        (.date, ["date", "booking date", "posted", "posting date", "transaction date", "day", "дата", "datum"]),
        (.amount, ["amount", "sum", "value", "сумма", "betrag"]),
        (.currency, ["currency", "ccy", "валюта"]),
        (.account, ["account", "счет", "счёт", "konto"]),
        (.group, ["group", "category group", "группа"]),
        (.category, ["category", "категория", "kategorie"]),
        (.payee, ["payee", "merchant", "name", "counterparty", "получатель", "контрагент"]),
        (.repeat, ["repeat", "repeats", "frequency", "повтор", "периодичность"]),
        (
            .note,
            [
                "note", "memo", "comment", "description", "details", "примечание", "комментарий", "назначение",
                "описание",
            ]
        ),
    ]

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
        // The formatter also reads another separator, so only another order of the parts is an ambiguity.
        settings.ambiguousDateFormats = Set(fitting.map { $0.filter(\.isLetter) }).count > 1 ? fitting : []
        settings.encoding = file.table.encoding
        return settings
    }

    static func guessColumns(_ headers: [String]) -> [NativeImportTarget: String] {
        var result: [NativeImportTarget: String] = [:]
        var used: Set<String> = []
        for exact in [true, false] {
            for (target, words) in headerWords where result[target] == nil {
                let match = headers.first { header in
                    let key = NativeImportValues.key(header).trimmingCharacters(in: .whitespaces)
                    return !used.contains(header)
                        && words.contains { exact ? key == $0 : key.contains($0) }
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
