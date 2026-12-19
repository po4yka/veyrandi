import Foundation
public import VeyrandiCore

public struct NativeOverviewMonthChange: Hashable, Sendable {
    public struct Category: Hashable, Sendable {
        public let categoryID: EntityID<VeyrandiCore.Category>?
        public let name: String?
        public let current: ExactQuantity
        public let previous: ExactQuantity
        public let change: ExactQuantity
    }

    public let period: FinancialDateRange
    public let comparisonPeriod: FinancialDateRange
    public let closed: Bool
    public let total: ExactQuantity?
    public let previousTotal: ExactQuantity?
    public let change: ExactQuantity?
    public let missingRates: [Currency]
    public let isIncomplete: Bool
    public let estimates: NativeSpendingEstimates
    public let categories: [Category]

    public var hasPreviousSpending: Bool { previousTotal != nil || isIncomplete }
}

public enum NativeOverviewLeft: Hashable, Sendable {
    case budget(NativePlanningLead, name: String)
    case noBudget
}

enum NativeOverviewMonthProjection {
    static func change(read: FinancialEngineRead, query: NativeOverviewQuery) throws -> NativeOverviewMonthChange? {
        guard query.period.start <= query.today else { return nil }
        let coveredEnd = min(query.period.end, query.today)
        let elapsed = query.period.start.days(to: coveredEnd)
        let previousMonth = try NativeStoryMonth(containing: query.period.start).previous().period
        let previousEnd = try previousMonth.start.adding(
            days: min(elapsed, previousMonth.start.days(to: previousMonth.end)))
        let period = try FinancialDateRange(start: query.period.start, end: coveredEnd)
        let comparison = try FinancialDateRange(start: previousMonth.start, end: previousEnd)
        let selected = try NativeOverviewProjection.report(read: read, query: query, period: period)
        let old = try NativeOverviewProjection.report(read: read, query: query, period: comparison)
        guard let current = selected.value, let last = old.value else {
            throw DomainValidationError.invalidState("overview month report")
        }
        let missing = Set(
            (current.rows + last.rows).filter { ($0.income || $0.expense || $0.refund) && $0.value == nil }
                .map(\.original.currency))
        let spends: (FinancialReportRow) -> Bool = { $0.expense || $0.refund }
        let total = current.flowTotalsComplete ? current.totals.netSpending : nil
        let prior =
            last.flowTotalsComplete && last.rows.contains(where: spends) ? last.totals.netSpending : nil
        let change = try total.flatMap { value in try prior.map { try value.subtracting($0) } }
        return try .init(
            period: period, comparisonPeriod: comparison, closed: query.period.end < query.today,
            total: total, previousTotal: prior, change: change,
            missingRates: missing.sorted { $0.code < $1.code },
            isIncomplete: !current.flowTotalsComplete || !last.flowTotalsComplete,
            estimates: .init(
                previous: ReportQualification.spending(prior, rows: last.rows),
                current: ReportQualification.spending(total, rows: current.rows)),
            categories: change == nil ? [] : categories(current: current, previous: last, book: read.ledger))
    }

    static func left(
        read: FinancialEngineRead, query: NativeOverviewQuery, budgets: [NativeOverviewBudget]
    ) -> NativeOverviewLeft? {
        guard query.period.contains(query.today) else { return nil }
        let limits = read.ledger.planning.budgets.filter {
            $0.budget.definition.mode == .expenseLimit && $0.budget.metadata.state.isActive
        }
        if limits.isEmpty { return budgets.isEmpty ? .noBudget : nil }
        guard let lead = NativePlanningLead.make(read: read, today: query.today, rates: query.rates),
            let plan = limits.first(where: { $0.budget.id == lead.budgetID })
        else { return nil }
        return .budget(lead, name: plan.budget.definition.name)
    }

    private static func categories(
        current: FinancialReport, previous: FinancialReport, book: LedgerBook
    ) throws -> [NativeOverviewMonthChange.Category] {
        let names = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        let zero = ExactQuantity(value: .zero, unit: current.totals.netSpending.unit)
        func spending(_ report: FinancialReport) throws -> [EntityID<VeyrandiCore.Category>?: ExactQuantity] {
            var result: [EntityID<VeyrandiCore.Category>?: ExactQuantity] = [:]
            for group in try report.grouped(by: .category) {
                guard group.rows.contains(where: { $0.expense || $0.refund }), case .category(let value) = group.key
                else { continue }
                result[value?.id] = group.netSpending
            }
            return result
        }
        let now = try spending(current)
        let before = try spending(previous)
        let keys = Set(now.keys).union(before.keys)
        let rows = try keys.map { key in
            let value = now[key] ?? zero
            let old = before[key] ?? zero
            return NativeOverviewMonthChange.Category(
                categoryID: key, name: key.flatMap { names[$0] }, current: value, previous: old,
                change: try value.subtracting(old))
        }
        return try rows.filter { !$0.change.value.isZero }.sorted { lhs, rhs in
            let left = lhs.change.value.isNegative ? try lhs.change.value.negated() : lhs.change.value
            let right = rhs.change.value.isNegative ? try rhs.change.value.negated() : rhs.change.value
            let order = try left.compared(to: right)
            if order != .orderedSame { return order == .orderedDescending }
            return (lhs.categoryID?.rawValue.uuidString ?? "") < (rhs.categoryID?.rawValue.uuidString ?? "")
        }
    }
}
