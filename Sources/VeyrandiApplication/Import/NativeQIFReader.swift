public import Foundation
import VeyrandiCore

/// Reads QIF history files. Each split line is one row with the note `Split {i} of {n}`; a `[Account]` category is
/// a transfer and becomes the note `Transfer to {account}`. A file with two or more account blocks gets Account and
/// Account type columns.
public enum NativeQIFReader {
    static let headers = ["Date", "Amount", "Payee", "Memo", "Category", "Account", "Account type"]

    struct Record {
        var fields: [Character: String] = [:]
        var splits: [(category: String, memo: String, amount: String)] = []
    }

    struct Block {
        var account: String
        var type: String
        var records: [Record] = []
    }

    public static func read(
        _ data: Data, name: String, encoding: NativeTextEncoding? = nil
    ) throws -> NativeBankFileTable {
        let (text, encoding) = try NativeDelimitedReader.decode(data, encoding: encoding)
        let blocks = parse(text).filter { !$0.records.isEmpty }
        guard !blocks.isEmpty else { throw NativeBankFileError.noRecords }
        let many = blocks.count > 1
        let dayFirst = blocks.contains { $0.records.contains { isDayFirst($0.fields["D"] ?? "") } }
        var rows: [[String]] = []
        for block in blocks {
            for record in block.records {
                rows += self.rows(record, dayFirst: dayFirst).map { $0 + (many ? [block.account, block.type] : []) }
            }
        }
        let columns = many ? headers : Array(headers.prefix(5))
        let sheet = try NativeBankFileSheet(name: name, headers: columns, rows: rows)
        var fields: [NativeImportTarget: String] = [
            .date: "Date", .amount: "Amount", .payee: "Payee", .note: "Memo", .category: "Category",
        ]
        if many { fields[.account] = "Account"; fields[.accountType] = "Account type" }
        return try NativeBankFileTable(
            format: .qif, sheets: [sheet],
            hints: .init(fieldColumns: fields, dateFormat: "yyyy-MM-dd", decimalSeparator: ".", expenseSign: .negative),
            encoding: encoding)
    }

    static func rows(_ record: Record, dayFirst: Bool = false) -> [[String]] {
        let date = self.date(record.fields["D"] ?? "", dayFirst: dayFirst)
        let payee = record.fields["P"] ?? ""
        let memo = record.fields["M"] ?? ""
        guard !record.splits.isEmpty else {
            let (category, note) = category(record.fields["L"] ?? "")
            return [[date, amount(record.fields["T"] ?? record.fields["U"] ?? ""), payee, join(memo, note), category]]
        }
        return record.splits.enumerated().map { index, split in
            let (category, note) = category(split.category)
            let splitNote = "Split \(index + 1) of \(record.splits.count)"
            return [
                date, amount(split.amount), payee, join(join(split.memo.isEmpty ? memo : split.memo, note), splitNote),
                category,
            ]
        }
    }

    static func parse(_ text: String) -> [Block] {
        var parser = Parser()
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard let code = line.first else { continue }
            let value = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
            if code == "!" {
                parser.header(value.lowercased())
            } else if parser.inAccountList {
                parser.account(code, value)
            } else {
                parser.record(code, value)
            }
        }
        // A file may end without the final `^`; its last record still counts.
        parser.finishRecord()
        return parser.blocks
    }

    /// `!Account` lists give the name and type of the next `!Type:` block. An account number is not a name.
    struct Parser {
        var blocks: [Block] = []
        var pendingAccount: (name: String, type: String)?
        var inAccountList = false
        var current = Record()
        var synthetic = 0
        /// True inside a list that holds no transactions, such as `!Type:Cat`, `!Type:Class`, or `!Type:Memorized`.
        var skipping = false
        private static let transactionTypes: Set<String> = ["bank", "cash", "ccard", "invst", "port", "oth a", "oth l"]

        mutating func finishRecord() {
            if !skipping, !current.fields.isEmpty, !blocks.isEmpty { blocks[blocks.count - 1].records.append(current) }
            current = Record()
        }

        mutating func header(_ header: String) {
            finishRecord()
            if header == "account" {
                inAccountList = true
                pendingAccount = ("", "bank")
                return
            }
            guard header.hasPrefix("type:") else { return }
            inAccountList = false
            let word = String(header.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            skipping = !Self.transactionTypes.contains(word)
            guard !skipping else { return }
            let type = NativeQIFReader.accountType(word, fallback: pendingAccount?.type)
            synthetic += 1
            let given = pendingAccount?.name ?? ""
            blocks.append(Block(account: given.isEmpty ? "\(type.label) \(synthetic)" : given, type: type.value))
            pendingAccount = nil
        }

        mutating func account(_ code: Character, _ value: String) {
            if code == "N" { pendingAccount?.name = value.allSatisfy(\.isNumber) ? "" : value }
            if code == "T" {
                pendingAccount?.type = NativeQIFReader.accountType(value.lowercased(), fallback: nil).value
            }
        }

        mutating func record(_ code: Character, _ value: String) {
            guard !blocks.isEmpty, !skipping else { return }
            let last = current.splits.count - 1
            switch code {
            case "^":
                finishRecord()
            case "S": current.splits.append((value, "", ""))
            case "E": if last >= 0 { current.splits[last].memo = value }
            case "$": if last >= 0 { current.splits[last].amount = value }
            default: current.fields[code] = value
            }
        }
    }

    static func accountType(_ word: String, fallback: String?) -> (label: String, value: String) {
        switch word {
        case "ccard": ("Card", "credit")
        case "cash": ("Cash", "cash")
        case "invst", "port": ("Investment", "investment")
        case "oth a": ("Asset", fallback ?? "savings")
        case "oth l": ("Liability", fallback ?? "credit")
        default: ("Checking", fallback ?? "bank")
        }
    }

    /// `[Savings]` is a transfer; `Food:Groceries` stays a category text with its group.
    static func category(_ value: String) -> (category: String, note: String) {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("["), let end = trimmed.firstIndex(of: "]") else {
            return (trimmed.split(separator: "/").first.map(String.init) ?? trimmed, "")
        }
        return ("", "Transfer to \(trimmed[trimmed.index(after: trimmed.startIndex)..<end])")
    }

    static func join(_ first: String, _ second: String) -> String {
        [first, second].filter { !$0.isEmpty }.joined(separator: "; ")
    }
}
