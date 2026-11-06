public import Foundation
public import VeyrandiCore

/// The minimal scoped items that App Intent pickers and the Find action read. The host app writes it from the mounted
/// ledger. It holds no credential and no ledger authority, and hidden mode removes every amount before it is written.
public struct NativeAutomationCatalog: Hashable, Sendable, Codable {
    public enum Kind: String, Hashable, Sendable, Codable { case record, account, category, budget, goal, service, due }

    public struct Item: Hashable, Sendable, Codable {
        public let kind: Kind
        /// The stable identifier. A rename does not change it.
        public let id: String
        public let name: String
        public let currency: String?
        public let date: FinancialDate?
        /// The signed amount in its original currency. Nil when hidden or unknown.
        public let amount: SystemSurfaceAmount?
        public let permitsExpense: Bool
        public let permitsIncome: Bool

        public init(
            kind: Kind, id: String, name: String, currency: String? = nil, date: FinancialDate? = nil,
            amount: SystemSurfaceAmount? = nil, permitsExpense: Bool = false, permitsIncome: Bool = false
        ) {
            self.kind = kind; self.id = id; self.name = name; self.currency = currency; self.date = date
            self.amount = amount; self.permitsExpense = permitsExpense; self.permitsIncome = permitsIncome
        }
    }

    public struct Filter: Hashable, Sendable {
        public static let maximumLimit = 100
        public let kind: Kind
        public let text: String?
        public let from: FinancialDate?
        public let through: FinancialDate?
        public let limit: Int

        public init(
            kind: Kind, text: String? = nil, from: FinancialDate? = nil, through: FinancialDate? = nil, limit: Int = 20
        ) {
            self.kind = kind; self.text = text; self.from = from; self.through = through
            self.limit = min(max(limit, 1), Self.maximumLimit)
        }
    }

    public struct FindResult: Hashable, Sendable {
        public let items: [Item]
        public let truncated: Bool
        /// One signed total for each original currency. Empty when hidden or truncated: a partial total is no total.
        public let totals: [Money]
        public let amountsHidden: Bool
    }

    /// The newest records that the catalog keeps.
    public static let recordLimit = 200

    public let spaceID: UUID
    public let spaceName: String
    public let day: FinancialDate
    public let amountsHidden: Bool
    /// True when older or detailed records are not in `items`.
    public let recordsTruncated: Bool
    public let items: [Item]

    public static func make(
        book: LedgerBook, spaceName: String, today: FinancialDate, upcoming: [SystemSurfaceUpcoming.Item],
        amountsHidden: Bool
    ) -> Self {
        let records = records(book: book, today: today)
        let items =
            accounts(book) + categories(book) + plans(book) + upcoming.map(dueItem) + records.items
        return .init(
            spaceID: book.spaceID.rawValue, spaceName: spaceName, day: today,
            amountsHidden: amountsHidden, recordsTruncated: records.truncated,
            items: amountsHidden ? items.map(\.withoutAmount) : items)
    }

    /// Finds items of one kind. A due item before `today` is no longer due, however old the catalog is. Records stop at
    /// the day of the catalog.
    public func find(_ filter: Filter, today: FinancialDate? = nil) -> FindResult {
        let matches = items.filter { item in
            guard item.kind == filter.kind else { return false }
            if item.kind == .due, let date = item.date, date < today ?? day { return false }
            if let text = filter.text, !text.isEmpty, !item.name.localizedCaseInsensitiveContains(text) {
                return false
            }
            if filter.from != nil || filter.through != nil {
                guard let date = item.date else { return false }
                if let from = filter.from, date < from { return false }
                if let through = filter.through, through < date { return false }
            }
            return true
        }
        let truncated = matches.count > filter.limit || (filter.kind == .record && recordsTruncated)
        return FindResult(
            items: Array(matches.prefix(filter.limit)), truncated: truncated,
            totals: truncated || amountsHidden ? [] : Self.totals(matches), amountsHidden: amountsHidden)
    }

    public static func encode(_ catalog: Self) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(catalog)
    }

    public static func decode(_ data: Data) throws -> Self {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Self.self, from: data)
    }

    /// A due item with no amount, or an estimated amount, makes the total inexact, so there is no total. A transfer
    /// record has no amount by design and moves nothing in or out of the total.
    private static func totals(_ items: [Item]) -> [Money] {
        guard !items.contains(where: { ($0.kind == .due && $0.amount == nil) || $0.amount?.isEstimated == true })
        else { return [] }
        var byCurrency: [String: Money] = [:]
        for money in items.compactMap({ $0.amount?.money }) {
            let code = money.currency.code
            guard let current = byCurrency[code] else {
                byCurrency[code] = money
                continue
            }
            guard let sum = try? current.adding(money) else { return [] }
            byCurrency[code] = sum
        }
        return byCurrency.keys.sorted().compactMap { byCurrency[$0] }
    }

    private static func accounts(_ book: LedgerBook) -> [Item] {
        book.units.compactMap { unit in
            guard unit.metadata.state.isActive,
                let account = book.accounts.first(where: { $0.id == unit.account.id }),
                account.metadata.state.isActive
            else { return nil }
            return Item(
                kind: .account, id: unit.id.rawValue.uuidString, name: account.name, currency: unit.currency.code)
        }
    }

    private static func categories(_ book: LedgerBook) -> [Item] {
        book.catalog.categories.filter(\.metadata.state.isActive).map { category in
            Item(
                kind: .category, id: category.id.rawValue.uuidString, name: category.name,
                permitsExpense: category.applicability.permits(.expense, direction: .outgoing),
                permitsIncome: category.applicability.permits(.income, direction: .incoming))
        }
    }

    private static func plans(_ book: LedgerBook) -> [Item] {
        let planning = book.planning
        let budgets = planning.budgets.filter(\.budget.metadata.state.isActive).map {
            Item(kind: .budget, id: $0.budget.id.rawValue.uuidString, name: $0.budget.definition.name)
        }
        let goals = planning.goals.filter(\.metadata.state.isActive).compactMap { goal -> Item? in
            guard let target = planning.targets.first(where: { $0.id == goal.target.id }) else { return nil }
            return Item(kind: .goal, id: goal.id.rawValue.uuidString, name: target.name)
        }
        let services = planning.subscriptions.filter(\.subscription.metadata.state.isActive).map {
            Item(kind: .service, id: $0.subscription.id.rawValue.uuidString, name: $0.subscription.name)
        }
        return budgets + goals + services
    }

    private static func dueItem(_ item: SystemSurfaceUpcoming.Item) -> Item {
        Item(
            kind: .due, id: item.id, name: item.title, currency: item.amount?.money.currency.code, date: item.date,
            amount: item.amount)
    }

    private static func records(book: LedgerBook, today: FinancialDate) -> (items: [Item], truncated: Bool) {
        let ordered = book.events.filter { $0.metadata.state.isActive && $0.dates.financialDate <= today }.sorted {
            if $0.dates.financialDate != $1.dates.financialDate {
                return $0.dates.financialDate > $1.dates.financialDate
            }
            if $0.dates.recordedAt != $1.dates.recordedAt { return $0.dates.recordedAt > $1.dates.recordedAt }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        var items: [Item] = []
        var skipped = ordered.count > recordLimit
        for event in ordered.prefix(recordLimit) {
            guard let operation = try? NativeEntryRecentOperation(event: event, book: book),
                let amount = signed(operation)
            else {
                // A record with detailed components has no one signed amount here, so the coverage is partial.
                skipped = true
                continue
            }
            let name = recordName(event, book: book)
            items.append(
                Item(
                    kind: .record, id: event.id.rawValue.uuidString, name: name,
                    currency: amount.currency.code, date: event.dates.financialDate,
                    amount: operation.kind == .transfer ? nil : SystemSurfaceAmount(amount)))
        }
        return (items, skipped)
    }

    private static func signed(_ operation: NativeEntryRecentOperation) -> Money? {
        operation.kind == .expense ? try? operation.amount.negated() : operation.amount
    }

    /// The category or the note. It is empty when the record has neither, and the action names it for the locale.
    private static func recordName(_ event: LedgerEvent, book: LedgerBook) -> String {
        guard let draft = try? NativeEntryDraft.editing(event, book: book) else { return "" }
        if let category = book.catalog.categories.first(where: { $0.id == draft.category?.id }) {
            return category.name
        }
        return draft.note
    }
}

extension NativeAutomationCatalog.Item {
    fileprivate var withoutAmount: Self {
        .init(
            kind: kind, id: id, name: name, currency: currency, date: date, amount: nil,
            permitsExpense: permitsExpense, permitsIncome: permitsIncome)
    }
}
