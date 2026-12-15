import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeImportFile: Hashable, Sendable {
    public let name: String
    public let digest: String
    public let table: NativeBankFileTable
    public let encodings: [NativeTextEncoding]
    public let lines: [String: NativeImportSourceLine]

    public init(
        name: String, digest: String, table: NativeBankFileTable, encodings: [NativeTextEncoding] = [],
        lines: [String: NativeImportSourceLine] = [:]
    ) {
        self.name = name
        self.digest = digest
        self.table = table
        self.encodings = encodings
        self.lines = lines
    }

    var isHistory: Bool { !lines.isEmpty }

    public static func open(_ data: Data, fileName: String, encoding: NativeTextEncoding? = nil) throws -> Self {
        let table = try NativeBankFileReader.read(data, fileName: fileName, encoding: encoding)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        let encodings = table.encoding == nil ? [] : NativeTextEncoding.choices(for: data)
        return .init(name: fileName, digest: digest, table: table, encodings: encodings)
    }
}

public struct NativeImportSourceLine: Hashable, Sendable {
    public let origin: LedgerEventOrigin
    public let source: LedgerEventImport
    public let reference: String
    public let isRefund: Bool

    public init(origin: LedgerEventOrigin, reference: String, isRefund: Bool = false) throws {
        guard let source = origin.imported, !reference.isEmpty else {
            throw DomainValidationError.invalidValue("import source line")
        }
        self.origin = origin
        self.source = source
        self.reference = reference
        self.isRefund = isRefund
    }

    public var bankImportRow: UUID { NativeImportIdentity.uuid([source.sourceLabel, "bank-row", reference]) }
}

public enum NativeImportAccountChoice: String, Hashable, Sendable, CaseIterable {
    case create, target, skip
}

public struct NativeImportAccountEdit: Hashable, Sendable {
    public var name: String
    public var type: AccountType
    public var choice: NativeImportAccountChoice
    public var currency: Currency?

    public init(name: String, type: AccountType, choice: NativeImportAccountChoice, currency: Currency? = nil) {
        self.name = name
        self.type = type
        self.choice = choice
        self.currency = currency
    }
}

public struct NativeImportSettings: Hashable, Sendable {
    public var sheet: Int
    public var columns: [NativeImportTarget: String]
    public var dateFormat: String
    public var ambiguousDateFormats: [String] = []
    public var otherDateOrder: String? {
        guard ambiguousDateFormats.contains(dateFormat) else { return nil }
        let order = { (format: String) in format.filter(\.isLetter) }
        let others = ambiguousDateFormats.filter { order($0) != order(dateFormat) }
        let marks = dateFormat.filter { !$0.isLetter }
        return others.first { $0.filter { !$0.isLetter } == marks } ?? others.first
    }
    public var decimalSeparator: String
    public var expenseSign: ImportExpenseSign
    public var encoding: NativeTextEncoding?
    public var target: EntityID<AccountUnit>?
    public var currency: Currency?
    public var accountEdits: [String: NativeImportAccountEdit]
    public var excluded: Set<String>
    public var ambiguousAccounts: [String: EntityID<AccountUnit>] = [:]
    public var keptDuplicates: Set<String> = []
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
    case date, amount, precision, currency, account, category, transfer, opening, splitTotal, splitIncomplete
}

public enum NativeImportRowState: Hashable, Sendable {
    case ready
    case excluded
    case skipped
    case duplicate
    case possibleDuplicate(NativeRecordMatch)
    case failed([NativeImportIssue])
}

public enum NativeImportAccountRef: Hashable, Sendable {
    case existing(AccountUnit)
    case planned(String)
}

public enum NativeImportTransfer: Hashable, Sendable {
    case account(NativeImportAccountRef)
    case outside
}

public enum NativeImportCategoryRef: Hashable, Sendable {
    case existing(ScopedReference<VeyrandiCore.Category>)
    case planned(String)
}

public struct NativeImportRow: Hashable, Sendable, Identifiable {
    public let id: String
    public internal(set) var state: NativeImportRowState
    public let date: FinancialDate?
    public let amount: Money?
    public let isIncome: Bool
    public let purpose: ComponentPurpose
    public let account: NativeImportAccountRef?
    public let transfer: NativeImportTransfer?
    public let category: NativeImportCategoryRef?
    public let counterparty: ScopedReference<Counterparty>?
    public let note: String
    public let repeatNotRecognized: Bool
}
