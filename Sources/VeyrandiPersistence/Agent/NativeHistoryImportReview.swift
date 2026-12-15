import Foundation
public import VeyrandiCore

public struct NativeHistoryImportReview: Sendable {
    public enum RowState: Sendable, Hashable {
        case included, excluded, possibleDuplicate, notAddable
    }

    public enum Balance: Sendable, Hashable {
        case unavailable, explained
        case difference(Money)
    }

    public struct Source: Sendable, Hashable, Identifiable {
        public var id: String { label }
        public let label: String
        public let kind: LedgerEventImport.SourceKind
        public let account: String
        public let rows: Int
        public let excluded: Bool
        public let balance: Balance
    }

    public struct Total: Sendable, Hashable {
        public let category: String?
        public let kind: String
        public let money: Money
    }

    public struct Capital: Sendable, Hashable {
        public let date: FinancialDate
        public let currency: Currency
        public let assets: Money?
        public let liabilities: Money?
        public let netWorth: Money?

        init(_ value: NativeHistoryCapital) throws {
            guard let date = NativeAgentValue.day(value.date) else {
                throw DomainValidationError.invalidState("capital date")
            }
            self.date = date
            let currency = try Currency(code: value.currency)
            self.currency = currency
            assets = try value.assets.map { try Money($0, currency: currency) }
            liabilities = try value.liabilities.map { try Money($0, currency: currency) }
            netWorth = try value.netWorth.map { try Money($0, currency: currency) }
        }
    }

    public struct Row: Sendable, Hashable, Identifiable {
        public let id: String
        public let source: String
        public let date: FinancialDate?
        public let kind: String
        public let money: Money
        public let account: String
        public let toAccount: String?
        public let category: String
        public let categoryInferred: Bool
        public let payee: String?
        public let note: String?
        public let quote: String?
        public let state: RowState
        public let conflictingOpening: FinancialDate?
        public let match: String?
        public let kept: Bool
        public let includedByAgent: Bool

        public var attention: Bool { state == .possibleDuplicate || state == .notAddable || kept || includedByAgent }
    }

    public struct Category: Sendable, Hashable, Identifiable {
        public let id: String
        public let name: String
        public let kinds: Set<String>
    }

    public let sources: [Source]
    public let rows: [Row]
    public let totals: [Total]
    public let categories: [Category]
    public let first: FinancialDate?
    public let last: FinancialDate?
    public let capital: [Capital]

    public var included: Int { rows.count { $0.state == .included } }

    public init(_ content: NativeHistoryContent, decision: NativeHistoryDecision, book: LedgerBook) throws {
        let draft = NativeHistoryContent(
            header: content.header, rows: content.rows, capital: content.capital, decision: decision)
        let check = try NativeHistoryCheck(draft, book: book)
        let evaluation = check.evaluation
        let sheet = NativeHistorySheet(header: content.header, book: book)
        let rows = try evaluation.rows.map { row in
            Row(
                id: row.key, source: row.source, date: NativeAgentValue.day(row.date), kind: row.kind,
                money: try Money(row.amount, currency: Currency(code: row.currency)),
                account: sheet.accountName(row.account) ?? row.account,
                toAccount: row.toAccount.map { sheet.accountName($0) ?? $0 }, category: Self.category(row.category),
                categoryInferred: row.inferred.contains(LedgerEventImport.Field.category.rawValue), payee: row.payee,
                note: row.note, quote: row.quote, state: evaluation.reviewState(row),
                conflictingOpening: evaluation.conflictingOpening(row), match: evaluation.match(row),
                kept: decision.includedRows.contains(row.key) && evaluation.reviewState(row) == .included,
                includedByAgent: row.allowDuplicate)
        }
        self.rows = rows.filter(\.attention) + rows.filter { !$0.attention }
        sources = try content.header.sources.map { source in
            let difference = try check.difference(source)
            return Source(
                label: source.label, kind: LedgerEventImport.SourceKind(rawValue: source.kind) ?? .other,
                account: sheet.accountName(source.account) ?? source.account,
                rows: content.rows.count { $0.source == source.label },
                excluded: decision.excludedSources.contains(source.label),
                balance: difference.map { $0.amount.isZero ? .explained : .difference($0) } ?? .unavailable)
        }
        totals = try check.totals().map { Total(category: $0.category, kind: $0.kind, money: $0.money) }
        let used = Set(rows.map(\.category))
        categories =
            book.catalog.categories.filter { $0.metadata.state.isActive || used.contains($0.id.rawValue.uuidString) }
            .map { category in
                let kinds: Set<String> =
                    switch category.applicability {
                    case .expense: ["expense", "refund"]
                    case .income: ["income"]
                    case .both: ["expense", "income", "refund"]
                    }
                return Category(
                    id: category.id.rawValue.uuidString, name: category.name,
                    kinds: category.metadata.state.isActive ? kinds : [])
            }
            + content.header.categories.map {
                Category(id: $0.key, name: $0.name, kinds: ["expense", "income", "refund"])
            }
        let dates = rows.compactMap(\.date)
        first = dates.min()
        last = dates.max()
        capital = try content.capital.map(Capital.init).sorted { $0.date < $1.date }
    }

    private static func category(_ value: String?) -> String {
        guard let value else { return "" }
        return UUID(uuidString: value)?.uuidString ?? value
    }
}
