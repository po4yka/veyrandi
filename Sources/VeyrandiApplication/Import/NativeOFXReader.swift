public import Foundation
import VeyrandiCore

public enum NativeOFXReader {
    static let headers = ["Date", "Amount", "Currency", "Payee", "Memo", "Type", "Account", "Account type"]

    struct Statement {
        var kind = "Checking"
        var accountType = "bank"
        var currency = ""
        var transactions: [[String: String]] = []
    }

    public static func read(
        _ data: Data, name: String, encoding: NativeTextEncoding? = nil
    ) throws -> NativeBankFileTable {
        let (text, encoding) = try decode(data, encoding: encoding)
        let statements = parse(text).filter { !$0.transactions.isEmpty }
        guard !statements.isEmpty else { throw NativeBankFileError.noTransactions }
        let many = statements.count > 1
        var rows: [[String]] = []
        var ids: [String] = []
        var transactions: [Int: String] = [:]
        for (index, statement) in statements.enumerated() {
            let account = "\(statement.kind) \(index + 1)"
            for (position, item) in statement.transactions.enumerated() {
                rows.append([
                    date(item["DTPOSTED"] ?? ""),
                    item["TRNAMT"]?.replacingOccurrences(of: ",", with: ".") ?? "",
                    item["CURSYM"] ?? statement.currency,
                    item["NAME"] ?? item["PAYEE"] ?? "", item["MEMO"] ?? "", item["TRNTYPE"] ?? "",
                    many ? account : "", many ? statement.accountType : "",
                ])
                if let id = item["FITID"], !id.isEmpty { transactions[ids.count] = id }
                let fitID = transactions[ids.count] ?? "row \(position + 1)"
                ids.append(many ? "\(account)#\(fitID)" : fitID)
            }
        }
        if Set(ids).count != ids.count { ids = ids.enumerated().map { "\($1)#\($0 + 1)" } }
        let columns = many ? headers : Array(headers.prefix(6))
        let sheet = try NativeBankFileSheet(
            name: name, headers: columns, rows: rows.map { Array($0.prefix(columns.count)) }, rowIDs: ids)
        var fields: [NativeImportTarget: String] = [
            .date: "Date", .amount: "Amount", .currency: "Currency", .payee: "Payee", .note: "Memo",
        ]
        if many { fields[.account] = "Account"; fields[.accountType] = "Account type" }
        var table = try NativeBankFileTable(
            format: .ofx, sheets: [sheet],
            hints: .init(fieldColumns: fields, dateFormat: "yyyy-MM-dd", decimalSeparator: ".", expenseSign: .negative),
            encoding: encoding)
        for (index, transaction) in transactions { table.transactionIDs[ids[index]] = transaction }
        return table
    }

    static func decode(
        _ data: Data, encoding: NativeTextEncoding? = nil
    ) throws -> (text: String, encoding: NativeTextEncoding?) {
        let header = (String(bytes: data.prefix(512), encoding: .isoLatin1) ?? "").uppercased()
        let latin9 = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.isoLatin9.rawValue)))
        let stated: String.Encoding? =
            header.contains("ISO-8859-15")
            ? latin9
            : header.contains("CHARSET:1252") || header.contains(/ISO-8859-1(?![0-9])/) ? .windowsCP1252 : nil
        if let stated, String(data: data, encoding: .utf8) == nil, !data.contains(0),
            let text = String(data: data, encoding: stated)
        {
            return (text, nil)
        }
        let decoded = try NativeDelimitedReader.decode(data, encoding: encoding)
        return (decoded.text, decoded.encoding)
    }

    static func parse(_ text: String) -> [Statement] {
        var parser = Parser()
        let body = text.range(of: "<OFX", options: .caseInsensitive).map { String(text[$0.lowerBound...]) } ?? text
        for token in body.components(separatedBy: "<").dropFirst() {
            guard let close = token.firstIndex(of: ">") else { continue }
            let tag = token[..<close].trimmingCharacters(in: .whitespaces).uppercased()
            let value = String(token[token.index(after: close)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            parser.read(tag: tag, value: value)
        }
        return parser.statements
    }

    struct Parser {
        var statements: [Statement] = []
        var current: Statement?
        var transaction: [String: String]?
        var aggregate: String?

        mutating func read(tag: String, value: String) {
            if readStatementFields(tag: tag, value: value) { return }
            switch tag {
            case "STMTRS", "CCSTMTRS":
                let card = tag == "CCSTMTRS"
                current = Statement(kind: card ? "Card" : "Checking", accountType: card ? "credit" : "bank")
            case "/STMTRS", "/CCSTMTRS":
                if let current { statements.append(current) }
                current = nil
            case "STMTTRN": transaction = [:]
            case "/STMTTRN":
                if let transaction { current?.transactions.append(transaction) }
                transaction = nil
                aggregate = nil
            default:
                guard !tag.hasPrefix("/"), !value.isEmpty, transaction != nil else { return }
                transaction?[tag] = NativeOFXReader.decodeEntities(value)
            }
        }

        private mutating func readStatementFields(tag: String, value: String) -> Bool {
            switch tag {
            case "CURDEF": current?.currency = value.uppercased()
            case "ACCTTYPE": if transaction == nil { NativeOFXReader.apply(accountType: value, to: &current) }
            case "CURRENCY", "ORIGCURRENCY": aggregate = tag
            case "/CURRENCY", "/ORIGCURRENCY": aggregate = nil
            case "CURSYM":
                if aggregate == "CURRENCY", !value.isEmpty { transaction?["CURSYM"] = value.uppercased() }
            default: return false
            }
            return true
        }
    }

    static func apply(accountType: String, to statement: inout Statement?) {
        switch accountType.uppercased() {
        case "SAVINGS": statement?.kind = "Savings"; statement?.accountType = "savings"
        case "CREDITLINE": statement?.kind = "Credit line"; statement?.accountType = "credit"
        default: break
        }
    }

    static func date(_ value: String) -> String {
        let digits = value.prefix(8)
        guard digits.count == 8, digits.allSatisfy(\.isNumber) else { return value }
        let text = String(digits)
        return "\(text.prefix(4))-\(text.dropFirst(4).prefix(2))-\(text.suffix(2))"
    }

    static func decodeEntities(_ value: String) -> String {
        value.replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}
