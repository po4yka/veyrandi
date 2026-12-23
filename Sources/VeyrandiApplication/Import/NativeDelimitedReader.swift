public import Foundation

public enum NativeDelimitedReader {
    static let delimiters: [Character] = ["\t", ";", "|", ","]

    public static func read(
        _ data: Data, name: String, encoding: NativeTextEncoding? = nil
    ) throws -> NativeBankFileTable {
        let (text, encoding) = try decode(data, encoding: encoding)
        let delimiter = sniff(text)
        let records = split(text, delimiter: delimiter).filter { row in
            row.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        guard let first = records.first else { throw NativeBankFileError.empty }
        let headless = first.contains(where: isDate)
        let rows = headless ? records : Array(records.dropFirst())
        guard !rows.isEmpty else { throw NativeBankFileError.empty }
        guard first.count > 1, NativeTableHeaders.nameDate(first) || looksLikeTable(rows, width: first.count)
        else { throw NativeBankFileError.notATable }
        let width = headless ? rows.map(\.count).max() ?? first.count : first.count
        let headers = NativeTableHeaders.names(headless ? Array(repeating: "", count: width) : first)
        let sheet = try NativeBankFileSheet(name: name, headers: headers, rows: rows)
        return try NativeBankFileTable(format: .delimited, sheets: [sheet], encoding: encoding)
    }

    private static func looksLikeTable(_ rows: [[String]], width: Int) -> Bool {
        let sample = rows.prefix(50)
        let cells = sample.joined()
        return cells.contains(where: isDate)
            || (sample.allSatisfy { $0.count == width } && cells.contains { $0.contains(where: \.isNumber) })
    }

    private static func isDate(_ cell: String) -> Bool { !NativeImportValues.dateFormats(for: [cell]).isEmpty }

    static func decode(
        _ data: Data, encoding: NativeTextEncoding? = nil
    ) throws -> (text: String, encoding: NativeTextEncoding) {
        let choices = NativeTextEncoding.choices(for: data)
        guard let encoding = encoding ?? choices.first, choices.contains(encoding), let text = encoding.text(data)
        else { throw NativeBankFileError.unreadable }
        return (text, encoding)
    }

    static func sniff(_ text: String) -> Character {
        let sample = String(text.prefix(65_536))
        var best: (delimiter: Character, count: Int) = (",", 1)
        for delimiter in delimiters {
            var records = split(sample, delimiter: delimiter)
            if sample.count < text.count, records.count > 1 { records.removeLast() }
            let counts = records.filter { $0 != [""] }.prefix(5).map(\.count)
            guard let shared = counts.min(), shared > best.count, Set(counts).count == 1 else { continue }
            best = (delimiter, shared)
        }
        return best.delimiter
    }

    static func split(_ text: String, delimiter: Character) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var quoted = false
        var iterator = Array(text).makeIterator()
        var pending: Character?
        while let character = pending ?? iterator.next() {
            pending = nil
            if quoted {
                if character == "\"" {
                    let next = iterator.next()
                    if next == "\"" { field.append("\"") } else { quoted = false; pending = next }
                } else {
                    field.append(character)
                }
            } else if character == "\"" && field.isEmpty {
                quoted = true
            } else if character == delimiter {
                record.append(field)
                field = ""
            } else if character.isNewline {
                record.append(field)
                records.append(record)
                record = []
                field = ""
            } else {
                field.append(character)
            }
        }
        if !field.isEmpty || !record.isEmpty {
            record.append(field)
            records.append(record)
        }
        return records
    }
}

enum NativeTableHeaders {
    static let words: [(NativeImportTarget, [String])] = [
        (.accountType, ["account type", "тип счета", "tipo de cuenta"]),
        (
            .date,
            [
                "date", "booking date", "posted", "posting date", "transaction date", "day", "дата", "datum",
                "fecha", "fecha de transaccion", "fecha de operacion",
            ]
        ),
        (.amount, ["amount", "sum", "value", "сумма", "betrag", "monto", "importe", "valor", "cantidad"]),
        (.currency, ["currency", "ccy", "валюта", "moneda", "divisa"]),
        (.account, ["account", "счет", "счёт", "konto", "cuenta"]),
        (.group, ["group", "category group", "группа", "grupo", "grupo de categorias"]),
        (.category, ["category", "категория", "kategorie", "categoria"]),
        (
            .payee,
            [
                "payee", "merchant", "name", "counterparty", "получатель", "контрагент",
                "beneficiario", "comercio", "establecimiento", "nombre",
            ]
        ),
        (
            .repeat,
            [
                "repeat", "repeats", "frequency", "повтор", "периодичность",
                "repetir", "frecuencia", "periodicidad",
            ]
        ),
        (
            .note,
            [
                "note", "memo", "comment", "description", "details", "примечание", "комментарий", "назначение",
                "описание", "nota", "descripcion", "concepto", "comentario", "detalle", "detalles",
            ]
        ),
    ]

    static func nameDate(_ cells: [String]) -> Bool {
        words.contains { target, words in
            target == .date
                && cells.contains { words.contains(NativeImportValues.key($0).trimmingCharacters(in: .whitespaces)) }
        }
    }

    static func names(_ cells: [String]) -> [String] {
        var seen: Set<String> = []
        return cells.enumerated().map { index, cell in
            let base = cell.trimmingCharacters(in: .whitespacesAndNewlines)
            var name = base.isEmpty ? "Column \(index + 1)" : base
            var suffix = 2
            while seen.contains(name) {
                name = "\(base.isEmpty ? "Column \(index + 1)" : base) \(suffix)"
                suffix += 1
            }
            seen.insert(name)
            return name
        }
    }
}
