public import VeyrandiCore

public enum NativeBankFileFormat: String, Hashable, Sendable, CaseIterable {
    case delimited, xlsx, xls, ofx, qif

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

public enum NativeBankFileError: Error, Hashable, Sendable {
    case unsupportedFormat
    case unreadable
    case lockedWorkbook
    case noTransactions
    case noRecords
    case empty
    case notATable
}

public struct NativeBankFileSheet: Hashable, Sendable {
    public let name: String
    public let headers: [String]
    public let rows: [[String]]
    public let rowIDs: [String]
    var splitGroups: [Range<Int>] = []
    var invalidSplitRows: Set<Int> = []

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

    public func column(_ header: String) -> [String] {
        guard let index = headers.firstIndex(of: header) else { return [] }
        return rows.map { $0[index] }
    }
}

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

public struct NativeBankFileTable: Hashable, Sendable {
    public let format: NativeBankFileFormat
    public let sheets: [NativeBankFileSheet]
    public let hints: NativeBankFileHints
    var transactionIDs: [String: String] = [:]
    public let formulaCount: Int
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

public enum NativeImportTarget: String, Hashable, Sendable, CaseIterable {
    case date, amount, currency, account, transfer, accountType, category, group, payee, note, `repeat`

    public var field: ImportField? {
        switch self {
        case .date: .date
        case .amount: .amount
        case .currency: .currency
        case .account: .account
        case .category: .category
        case .payee: .counterparty
        case .note: .note
        case .transfer, .accountType, .group, .repeat: nil
        }
    }
}
