public import Foundation
import VeyrandiCore

public struct NativeHistoryImport: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable {
        case open, submitted, approved, partlyAdded, added, rejected, removed
    }

    public struct Source: Codable, Hashable, Sendable {
        public let label: String
        public let kind: String
        public let account: String
        public let currency: String?
        public let firstMonth: String?
        public let lastMonth: String?
        public let openingBalance: String?
        public let closingBalance: String?
    }

    public struct PlannedAccount: Codable, Hashable, Sendable {
        public let key: String
        public let name: String
        public let currency: String
        public let type: String
    }

    public struct PlannedCategory: Codable, Hashable, Sendable {
        public let key: String
        public let name: String
    }

    public let id: UUID
    public let book: UUID
    public let grant: UUID
    public let agent: String
    public let createdAt: Date
    public var sources: [Source]
    public var accounts: [PlannedAccount]
    public var categories: [PlannedCategory]
    public var submittedAt: Date?
}

public struct NativeHistoryRow: Codable, Hashable, Sendable {
    public let source: String
    public let reference: String
    public let date: String
    public let kind: String
    public let amount: String
    public let currency: String
    public let account: String
    public let toAccount: String?
    public let category: String?
    public let payee: String?
    public let note: String?
    public let quote: String?
    public let inferred: [String]
    public let allowDuplicate: Bool

    public var key: String { Self.key(source, reference) }

    var isIncoming: Bool { kind == "income" || kind == "refund" }

    static func key(_ source: String, _ reference: String) -> String { "\(source)\u{1F}\(reference)" }
}

public struct NativeHistoryCapital: Codable, Hashable, Sendable {
    public let date: String
    public let currency: String
    public let assets: String?
    public let liabilities: String?
    public let netWorth: String?
}

public struct NativeHistoryDecision: Codable, Hashable, Sendable {
    public var state: NativeHistoryImport.State
    public var resolvedAt: Date
    public var excludedRows: Set<String>
    public var excludedSources: Set<String>
    public var includedRows: Set<String>
    public var categories: [String: String]
    public internal(set) var parts = 0
    var pendingRemoval: UUID?

    public init(
        state: NativeHistoryImport.State, resolvedAt: Date, excludedRows: Set<String> = [],
        excludedSources: Set<String> = [], includedRows: Set<String> = [], categories: [String: String] = [:]
    ) {
        self.state = state
        self.resolvedAt = resolvedAt
        self.excludedRows = excludedRows
        self.excludedSources = excludedSources
        self.includedRows = includedRows
        self.categories = categories
    }

    func corrected(_ row: NativeHistoryRow) -> NativeHistoryRow {
        guard let category = categories[row.key] else { return row }
        return NativeHistoryRow(
            source: row.source, reference: row.reference, date: row.date, kind: row.kind, amount: row.amount,
            currency: row.currency, account: row.account, toAccount: row.toAccount,
            category: category.isEmpty ? nil : category, payee: row.payee, note: row.note, quote: row.quote,
            inferred: row.inferred.filter { $0 != LedgerEventImport.Field.category.rawValue },
            allowDuplicate: row.allowDuplicate)
    }
}

public struct NativeHistoryContent: Hashable, Sendable {
    public let header: NativeHistoryImport
    public let rows: [NativeHistoryRow]
    public let capital: [NativeHistoryCapital]
    public let decision: NativeHistoryDecision?

    public var state: NativeHistoryImport.State {
        decision?.state ?? (header.submittedAt == nil ? .open : .submitted)
    }
}

struct NativeHistoryStageFile: Codable {
    let operation: UUID
    let digest: String
    let createdAt: Date
    let rows: [NativeHistoryRow]
    let capital: [NativeHistoryCapital]
    let reply: NativeAgentJSON
}
