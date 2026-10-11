import Foundation

public enum FinancialReportGrouping: Hashable, Sendable {
    case day, category, counterparty, purpose, currency, account, place
}
public enum FinancialReportGroupKey: Hashable, Sendable {
    case day(FinancialDate)
    case category(ScopedReference<Category>?)
    case counterparty(ScopedReference<Counterparty>?)
    case purpose(ComponentPurpose)
    case currency(Currency)
    case account(ScopedReference<Account>?)
    case place(ScopedReference<Place>?)
}
public struct FinancialReportGroup: Hashable, Sendable {
    public let key: FinancialReportGroupKey
    public let rows: [FinancialReportRow]
    public let income: ExactQuantity
    public let expenses: ExactQuantity
    public let refunds: ExactQuantity
    public let netSpending: ExactQuantity
    public let cashInflow: ExactQuantity
    public let cashOutflow: ExactQuantity
    public let netCashFlow: ExactQuantity
    /// Rows whose value is unknown; the income, expense and refund totals skip them.
    public let unknownValueRows: Int
    /// Rows with an unknown cash side; the cash totals skip the unknown side.
    public let unknownCashRows: Int
}

extension FinancialReport {
    public func grouped(by grouping: FinancialReportGrouping) throws -> [FinancialReportGroup] {
        let groups = Dictionary(grouping: rows) { row in
            Self.groupKey(row, grouping: grouping)
        }
        return try groups.map { key, rows in
            var income = ExactQuantity(value: .zero, unit: totals.income.unit)
            var expense = income
            var refund = income
            var cashInflow = income
            var cashOutflow = income
            for row in rows {
                if let value = row.cashInflow { cashInflow = try cashInflow.adding(value) }
                if let value = row.cashOutflow { cashOutflow = try cashOutflow.adding(value) }
                guard let amount = row.value else { continue }
                if row.income { income = try income.adding(amount) }
                if row.expense { expense = try expense.adding(amount) }
                if row.refund { refund = try refund.adding(amount) }
            }
            return try FinancialReportGroup(
                key: key, rows: rows, income: income,
                expenses: expense, refunds: refund, netSpending: expense.subtracting(refund),
                cashInflow: cashInflow, cashOutflow: cashOutflow, netCashFlow: cashInflow.subtracting(cashOutflow),
                unknownValueRows: rows.filter { $0.value == nil }.count,
                unknownCashRows: rows.filter { $0.cashInflow == nil || $0.cashOutflow == nil }.count)
        }.sorted { $0.key.precedes($1.key) }
    }

    private static func groupKey(
        _ row: FinancialReportRow, grouping: FinancialReportGrouping
    ) -> FinancialReportGroupKey {
        switch grouping {
        case .day: .day(row.date)
        case .category: .category(row.category)
        case .counterparty: .counterparty(row.counterparty)
        case .purpose: .purpose(row.purpose)
        case .currency: .currency(row.original.currency)
        case .account: .account(row.accounts.first)
        case .place: .place(row.place)
        }
    }
}

extension FinancialReportGroupKey {
    /// Calendar order for days, code order for currencies, declaration order for purposes, and id order for
    /// references with the absent key first. A report groups by one kind, so keys of different kinds never meet.
    fileprivate func precedes(_ other: Self) -> Bool {
        switch (self, other) {
        case (.day(let first), .day(let second)): first < second
        case (.currency(let first), .currency(let second)): first.code < second.code
        case (.purpose(let first), .purpose(let second)): Self.rank(first) < Self.rank(second)
        case (.category(let first), .category(let second)): Self.precedes(first?.id.rawValue, second?.id.rawValue)
        case (.counterparty(let first), .counterparty(let second)):
            Self.precedes(first?.id.rawValue, second?.id.rawValue)
        case (.account(let first), .account(let second)): Self.precedes(first?.id.rawValue, second?.id.rawValue)
        case (.place(let first), .place(let second)): Self.precedes(first?.id.rawValue, second?.id.rawValue)
        default: false
        }
    }

    private static func rank(_ purpose: ComponentPurpose) -> Int {
        ComponentPurpose.allCases.firstIndex(of: purpose) ?? ComponentPurpose.allCases.count
    }

    private static func precedes(_ first: UUID?, _ second: UUID?) -> Bool {
        guard let first else { return second != nil }
        guard let second else { return false }
        return first.uuidString < second.uuidString
    }
}
