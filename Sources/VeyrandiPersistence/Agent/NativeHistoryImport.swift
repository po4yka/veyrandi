public import Foundation

public struct NativeHistoryImport: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable {
        case open, submitted, approved, rejected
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

    public init(
        state: NativeHistoryImport.State, resolvedAt: Date, excludedRows: Set<String> = [],
        excludedSources: Set<String> = [], includedRows: Set<String> = []
    ) {
        self.state = state
        self.resolvedAt = resolvedAt
        self.excludedRows = excludedRows
        self.excludedSources = excludedSources
        self.includedRows = includedRows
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
