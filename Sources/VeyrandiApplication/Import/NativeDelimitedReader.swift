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
        let named = NativeTableHeaders.names(headless ? Array(repeating: "", count: width) : first)
        let (headers, signed) = NativeTableHeaders.signedByDirection(rows, headers: named)
        let sheet = try NativeBankFileSheet(name: name, headers: headers, rows: signed)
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
        (.accountType, ["account type", "тип счета", "账户类型"]),
        (
            .date,
            [
                "date", "booking date", "posted", "posting date", "transaction date", "day", "дата", "datum", "日期",
                "交易日期", "交易时间", "记账日期",
            ]
        ),
        (.amount, ["amount", "sum", "value", "сумма", "betrag", "金额", "交易金额", "金额(元)", "金额（元）"]),
        (.currency, ["currency", "ccy", "валюта", "币种", "货币"]),
        (.account, ["account", "счет", "счёт", "konto", "账户", "支付方式", "收/付款方式"]),
        (.group, ["group", "category group", "группа", "分类组"]),
        (.category, ["category", "категория", "kategorie", "分类", "类别", "交易分类"]),
        (.payee, ["payee", "merchant", "name", "counterparty", "получатель", "контрагент", "交易对方", "对方户名", "商户名称"]),
        (.repeat, ["repeat", "repeats", "frequency", "повтор", "периодичность"]),
        (
            .note,
            [
                "note", "memo", "comment", "description", "details", "примечание", "комментарий", "назначение",
                "описание", "备注", "摘要", "商品说明", "商品",
            ]
        ),
    ]

    static func signedByDirection(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        guard let direction = headers.firstIndex(of: "收/支"),
            let amount = headers.firstIndex(where: { ["金额", "金额(元)", "金额（元）", "交易金额"].contains($0) })
        else { return (headers, rows) }
        let currency = headers.contains { ["币种", "货币"].contains($0) } ? [] : ["CNY"]
        let signed = rows.map { row in
            var row = row + Array(repeating: "", count: max(0, headers.count - row.count))
            let value = row[amount].filter { !"¥￥".contains($0) }
            switch row[direction].trimmingCharacters(in: .whitespaces) {
            case "支出": row[amount] = "-" + value
            case "收入": row[amount] = value
            default: row[amount] = ""
            }
            return row + currency
        }
        return (headers + currency.map { _ in "币种" }, signed)
    }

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
