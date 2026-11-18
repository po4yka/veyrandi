public import VeyrandiCore

/// The file families that the bank-file import reads. A delimited file covers CSV, TSV, TAB, and TXT.
public enum NativeBankFileFormat: String, Hashable, Sendable, CaseIterable {
    case delimited, xlsx, xls, ofx, qif

    /// The format for a file name extension, or nil for an extension that the import does not read.
    public init?(fileExtension: String) {
        switch fileExtension.lowercased() {
        case "csv", "tsv", "tab", "txt": self = .delimited
        case "xlsx": self = .xlsx
        case "xls": self = .xls
        case "ofx", "qfx": self = .ofx
        case "qif": self = .qif
        default: return nil
        }
    }
}

/// A reason that a file gives no table. Each case has its own sentence in the import sheet.
public enum NativeBankFileError: Error, Hashable, Sendable {
    case unsupportedFormat
    case unreadable
    case lockedWorkbook
    case noTransactions
    case noRecords
    case empty
}

/// One sheet of text cells. Row identities are stable inside one file and never repeat.
public struct NativeBankFileSheet: Hashable, Sendable {
    public let name: String
    public let headers: [String]
    public let rows: [[String]]
    public let rowIDs: [String]

    public init(name: String, headers: [String], rows: [[String]], rowIDs: [String]? = nil) throws {
        let width = headers.count
        guard width > 0, !rows.isEmpty else { throw NativeBankFileError.empty }
        let ids = rowIDs ?? rows.indices.map { "row \($0 + 1)" }
        guard ids.count == rows.count, Set(ids).count == ids.count else {
            throw DomainValidationError.duplicateIdentity
        }
        self.name = name
        self.headers = headers
        self.rows = rows.map { row in
            row.count >= width ? Array(row.prefix(width)) : row + Array(repeating: "", count: width - row.count)
        }
        self.rowIDs = ids
    }

    /// The values of one column, in row order.
    public func column(_ header: String) -> [String] {
        guard let index = headers.firstIndex(of: header) else { return [] }
        return rows.map { $0[index] }
    }
}

/// A mapping that the file itself states. Bank files give it; a plain table leaves it empty.
public struct NativeBankFileHints: Hashable, Sendable {
    public let fieldColumns: [NativeImportTarget: String]
    public let dateFormat: String?
    public let decimalSeparator: String?
    public let expenseSign: ImportExpenseSign?

    public init(
        fieldColumns: [NativeImportTarget: String] = [:], dateFormat: String? = nil, decimalSeparator: String? = nil,
        expenseSign: ImportExpenseSign? = nil
    ) {
        self.fieldColumns = fieldColumns
        self.dateFormat = dateFormat
        self.decimalSeparator = decimalSeparator
        self.expenseSign = expenseSign
    }
}

/// The result of reading one file: one or more sheets and the mapping that the file states.
public struct NativeBankFileTable: Hashable, Sendable {
    public let format: NativeBankFileFormat
    public let sheets: [NativeBankFileSheet]
    public let hints: NativeBankFileHints
    /// Formula cells that the reader took as their cached value.
    public let formulaCount: Int
    /// The character set that the reader used, for a text file that states none. Other formats leave it nil.
    public let encoding: NativeTextEncoding?

    public init(
        format: NativeBankFileFormat, sheets: [NativeBankFileSheet], hints: NativeBankFileHints = .init(),
        formulaCount: Int = 0, encoding: NativeTextEncoding? = nil
    ) throws {
        guard !sheets.isEmpty else { throw NativeBankFileError.empty }
        self.format = format
        self.sheets = sheets
        self.hints = hints
        self.formulaCount = formulaCount
        self.encoding = encoding
    }
}

/// The columns a person can map. Seven are ledger import fields; the others plan accounts, category groups, and
/// repeating payments.
public enum NativeImportTarget: String, Hashable, Sendable, CaseIterable {
    case date, amount, currency, account, accountType, category, group, payee, note, `repeat`

    public var field: ImportField? {
        switch self {
        case .date: .date
        case .amount: .amount
        case .currency: .currency
        case .account: .account
        case .category: .category
        case .payee: .counterparty
        case .note: .note
        case .accountType, .group, .repeat: nil
        }
    }
}
