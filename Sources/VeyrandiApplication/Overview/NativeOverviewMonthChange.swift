import Foundation
public import VeyrandiCore

public struct NativeOverviewMonthChange: Hashable, Sendable {
    public struct Category: Hashable, Sendable {
        public let categoryID: EntityID<VeyrandiCore.Category>?
        public let name: String?
        public let color: CategoryColor?
        public let current: ExactQuantity
        public let previous: ExactQuantity
        public let change: ExactQuantity
        public let currentRecords: [EntityID<LedgerEvent>]
        public let previousRecords: [EntityID<LedgerEvent>]
        public let estimates: NativeSpendingEstimates
    }

    public struct Rest: Hashable, Sendable {
        public let count: Int
        public let current: ExactQuantity
        public let previous: ExactQuantity
        public let change: ExactQuantity
        public let estimates: NativeSpendingEstimates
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
    public let rest: Rest?
    public let previousDays: [NativeOverviewDay]

    public var leading: ArraySlice<Category> { categories.dropLast(rest?.count ?? 0) }
    public var comparesMonths: Bool {
        period.start.day == 1 && (!closed || period.end.addingDaysIfInRange(1)?.day == 1)
    }
    public var hasPreviousSpending: Bool { previousTotal != nil || isIncomplete }
    public var shadowDays: [NativeOverviewDay]? {
        comparesMonths && !isIncomplete && change != nil && !previousDays.isEmpty ? previousDays : nil
    }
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
        let whole = try NativeOverviewProjection.report(read: read, query: query, period: previousMonth)
        guard let current = selected.value, let last = old.value, let previous = whole.value else {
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
        let categories =
            change == nil ? [] : try categories(current: current, previous: last, book: read.ledger)
        return try .init(
            period: period, comparisonPeriod: comparison, closed: query.period.end < query.today,
            total: total, previousTotal: prior, change: change,
            missingRates: missing.sorted { $0.code < $1.code },
            isIncomplete: !current.flowTotalsComplete || !last.flowTotalsComplete,
            estimates: .init(
                previous: ReportQualification.spending(prior, rows: last.rows),
                current: ReportQualification.spending(total, rows: current.rows)),
            categories: categories, rest: rest(of: categories),
            previousDays: previous.flowTotalsComplete
                ? NativeOverviewReportProjection.days(report: previous, period: previousMonth, today: previousMonth.end)
                : [])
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

    private static func rest(
        of categories: [NativeOverviewMonthChange.Category]
    ) throws -> NativeOverviewMonthChange.Rest? {
        let shown = 5
        guard categories.count > shown + 1 else { return nil }
        let folded = categories.dropFirst(shown)
        let zero = ExactQuantity(value: .zero, unit: categories[0].change.unit)
        return try .init(
            count: folded.count,
            current: folded.reduce(zero) { try $0.adding($1.current) },
            previous: folded.reduce(zero) { try $0.adding($1.previous) },
            change: folded.reduce(zero) { try $0.adding($1.change) },
            estimates: .init(
                previous: folded.contains(where: \.estimates.previous),
                current: folded.contains(where: \.estimates.current)))
    }

    private static func categories(
        current: FinancialReport, previous: FinancialReport, book: LedgerBook
    ) throws -> [NativeOverviewMonthChange.Category] {
        let stored = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0) })
        let zero = ExactQuantity(value: .zero, unit: current.totals.netSpending.unit)
        func spending(_ report: FinancialReport) throws -> [EntityID<VeyrandiCore.Category>?: FinancialReportGroup] {
            var result: [EntityID<VeyrandiCore.Category>?: FinancialReportGroup] = [:]
            for group in try report.grouped(by: .category) {
                guard group.rows.contains(where: { $0.expense || $0.refund }), case .category(let value) = group.key
                else { continue }
                result[value?.id] = group
            }
            return result
        }
        func records(_ group: FinancialReportGroup?) -> [EntityID<LedgerEvent>] {
            NativeOverviewReportProjection.sources(group?.rows.filter { $0.expense || $0.refund } ?? [])
        }
        func isEstimated(_ group: FinancialReportGroup?) throws -> Bool {
            try group.map { try ReportQualification.spending($0.netSpending, rows: $0.rows) } ?? false
        }
        let now = try spending(current)
        let before = try spending(previous)
        let keys = Set(now.keys).union(before.keys)
        let rows = try keys.map { key in
            let value = now[key]?.netSpending ?? zero
            let old = before[key]?.netSpending ?? zero
            let category = key.flatMap { stored[$0] }
            return NativeOverviewMonthChange.Category(
                categoryID: key, name: category?.name, color: category?.color, current: value, previous: old,
                change: try value.subtracting(old), currentRecords: records(now[key]),
                previousRecords: records(before[key]),
                estimates: try .init(previous: isEstimated(before[key]), current: isEstimated(now[key])))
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
