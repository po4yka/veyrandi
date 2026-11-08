import CryptoKit
public import Foundation
public import VeyrandiCore

/// A file that the person picked: its name, the digest of its bytes, and the table that a reader made of it.
public struct NativeImportFile: Hashable, Sendable {
    public let name: String
    public let digest: String
    public let table: NativeBankFileTable

    public init(name: String, digest: String, table: NativeBankFileTable) {
        self.name = name
        self.digest = digest
        self.table = table
    }

    /// Reads the bytes with the reader for the file name extension. Call it off the main actor.
    public static func open(_ data: Data, fileName: String) throws -> Self {
        let table = try NativeBankFileReader.read(data, fileName: fileName)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return .init(name: fileName, digest: digest, table: table)
    }
}

/// What happens to the rows of an Account value that matches no open account.
public enum NativeImportAccountChoice: String, Hashable, Sendable, CaseIterable {
    case create, target, skip
}

/// The person's edits to one planned account. Without an edit, the plan uses the value from the file.
public struct NativeImportAccountEdit: Hashable, Sendable {
    public var name: String
    public var type: AccountType
    public var choice: NativeImportAccountChoice

    public init(name: String, type: AccountType, choice: NativeImportAccountChoice) {
        self.name = name
        self.type = type
        self.choice = choice
    }
}

/// The explicit choices of the map step. Mapping and evaluation create nothing.
public struct NativeImportSettings: Hashable, Sendable {
    public var sheet: Int
    public var columns: [NativeImportTarget: String]
    public var dateFormat: String
    public var decimalSeparator: String
    public var expenseSign: ImportExpenseSign
    /// The account unit for rows without an Account value, and for planned accounts with the choice `target`.
    public var target: EntityID<AccountUnit>?
    /// The currency of rows without a Currency value that go to a new account.
    public var currency: Currency?
    public var accountEdits: [String: NativeImportAccountEdit]
    public var excluded: Set<String>
    /// Rows that match a record and that the person keeps as separate records.
    public var keptDuplicates: Set<String> = []
    /// Rows whose Repeat proposal the person ticked. Each one creates a repeating payment at commit.
    public var repeating: Set<String> = []

    public init(
        sheet: Int = 0, columns: [NativeImportTarget: String] = [:], dateFormat: String = "yyyy-MM-dd",
        decimalSeparator: String = ".", expenseSign: ImportExpenseSign = .negative,
        target: EntityID<AccountUnit>? = nil, currency: Currency? = nil,
        accountEdits: [String: NativeImportAccountEdit] = [:], excluded: Set<String> = []
    ) {
        self.sheet = sheet
        self.columns = columns
        self.dateFormat = dateFormat
        self.decimalSeparator = decimalSeparator
        self.expenseSign = expenseSign
        self.target = target
        self.currency = currency
        self.accountEdits = accountEdits
        self.excluded = excluded
    }
}

public enum NativeImportIssue: String, Hashable, Sendable, CaseIterable {
    case date, amount, precision, currency, account, category
}

public enum NativeImportRowState: Hashable, Sendable {
    case ready
    case excluded
    /// The account choice of the row is Skip.
    case skipped
    /// An earlier import of the same file already wrote this row.
    case duplicate
    /// A record with the same date, amount, and payee exists. The row waits for Keep both.
    case possibleDuplicate(NativeRecordMatch)
    case failed([NativeImportIssue])
}

public enum NativeImportAccountRef: Hashable, Sendable {
    case existing(AccountUnit)
    case planned(String)
}

public enum NativeImportCategoryRef: Hashable, Sendable {
    case existing(ScopedReference<VeyrandiCore.Category>)
    case planned(String)
}

public struct NativeImportRow: Hashable, Sendable, Identifiable {
    public let id: String
    public let state: NativeImportRowState
    public let date: FinancialDate?
    /// The positive amount of the record.
    public let amount: Money?
    public let isIncome: Bool
    public let account: NativeImportAccountRef?
    public let category: NativeImportCategoryRef?
    public let counterparty: ScopedReference<Counterparty>?
    public let note: String
    /// The Repeat word names no cadence, so the row makes no repeating payment.
    public let repeatNotRecognized: Bool
}
