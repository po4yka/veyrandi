import Foundation
public import VeyrandiCore

public struct NativeAnalyticsFilter: Hashable, Sendable {
    public var period: FinancialDateRange?
    public var account: EntityID<Account>?
    public var category: EntityID<VeyrandiCore.Category>?

    public init() {}

    public var isEmpty: Bool { period == nil && account == nil && category == nil }

    public var count: Int {
        (period == nil ? 0 : 1) + (account == nil ? 0 : 1) + (category == nil ? 0 : 1)
    }

    func selection(in space: SpaceID) -> FinancialReportSelection {
        var selection = FinancialReportSelection()
        if let account { selection.accounts = [.init(spaceID: space, id: account)] }
        if let category { selection.categories = [.init(spaceID: space, id: category)] }
        return selection
    }
}

public struct NativeAnalyticsInput: Hashable, Sendable {
    public let read: FinancialEngineRead
    public let scope: NativeAnalyticsScope
    public let today: FinancialDate
    public let reportingCurrency: Currency
    public let rates: [ExchangeRateBasis]
    public let filter: NativeAnalyticsFilter
    public let includesImported: Bool

    public init(
        read: FinancialEngineRead, scope: NativeAnalyticsScope, today: FinancialDate,
        reportingCurrency: Currency, rates: [ExchangeRateBasis] = [], filter: NativeAnalyticsFilter = .init(),
        includesImported: Bool = true
    ) {
        self.read = read; self.scope = scope; self.today = today
        self.reportingCurrency = reportingCurrency; self.rates = rates; self.filter = filter
        self.includesImported = includesImported
    }

    public init(
        read: FinancialEngineRead, query: NativeOverviewQuery, range: NativeAnalyticsRange, period: FinancialDateRange
    ) throws {
        let scope = try NativeAnalyticsScope(range: range, containing: period.start, firstWeekday: query.firstWeekday)
        var filter = NativeAnalyticsFilter()
        if scope.period != period {
            filter.period = try .init(start: period.start, end: max(period.start, min(period.end, query.today)))
        }
        self.init(
            read: read, scope: scope, today: query.today, reportingCurrency: query.reportingCurrency,
            rates: query.rates, filter: filter, includesImported: query.includesImported)
    }

    public func filtered(by filter: NativeAnalyticsFilter) -> Self {
        .init(
            read: read, scope: scope, today: today, reportingCurrency: reportingCurrency, rates: rates, filter: filter,
            includesImported: includesImported)
    }

    func query(_ period: FinancialDateRange, _ selection: FinancialReportSelection) -> FinancialReportQuery {
        var selection = selection
        selection.includesImported = includesImported
        return .init(period: period, selection: selection)
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.read.basis == rhs.read.basis && lhs.scope == rhs.scope && lhs.today == rhs.today
            && lhs.reportingCurrency == rhs.reportingCurrency && lhs.rates == rhs.rates && lhs.filter == rhs.filter
            && lhs.includesImported == rhs.includesImported
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(read.basis); hasher.combine(scope); hasher.combine(today)
        hasher.combine(reportingCurrency); hasher.combine(filter); hasher.combine(includesImported)
    }
}

public struct NativeAnalyticsEstimate: Hashable, Sendable {
    public let income: Bool
    public let expense: Bool
    public let difference: Bool

    public init(income: Bool, expense: Bool, difference: Bool) {
        self.income = income; self.expense = expense; self.difference = difference
    }

    init(rows: [FinancialReportRow], income: ExactQuantity, expense: ExactQuantity, currency: Currency) throws {
        let inflow =
            try ReportQualification.usesConversion(rows.filter(\.income), currency: currency)
            || ReportQualification.wasRounded(income)
        let outflow = try ReportQualification.spending(expense, rows: rows)
        self.init(
            income: inflow, expense: outflow,
            difference: try inflow || outflow
                || ReportQualification.wasRounded(income.subtracting(expense)))
    }
}

public struct NativeAnalyticsPeriodRow: Hashable, Sendable {
    public let period: FinancialDateRange
    public let income: ExactQuantity?
    public let expense: ExactQuantity?
    public let difference: ExactQuantity?
    public let estimate: NativeAnalyticsEstimate
    public let events: [EntityID<LedgerEvent>]
}

public struct NativeAnalyticsAccountRow: Hashable, Sendable {
    public let accountID: EntityID<Account>
    public let name: String
    public let expense: ExactQuantity?
    public let isEstimated: Bool
    public let events: [EntityID<LedgerEvent>]
    public let life: NativeLifeTimeReportParts
}

public struct NativeAnalyticsContribution: Hashable, Sendable {
    public let categoryID: EntityID<VeyrandiCore.Category>?
    public let name: String?
    public let first: ExactQuantity
    public let second: ExactQuantity
    public let change: ExactQuantity
    public let estimates: NativeSpendingEstimates
    public let events: [EntityID<LedgerEvent>]
}

public struct NativeAnalyticsWeekComparison: Hashable, Sendable {
    public let first: FinancialDateRange
    public let second: FinancialDateRange
    public let firstTotal: ExactQuantity
    public let secondTotal: ExactQuantity
    public let change: ExactQuantity
    public let contributions: [NativeAnalyticsContribution]
    public let estimates: NativeSpendingEstimates
    public let holdsImported: Bool
    public let firstLife: NativeLifeTimeReportParts
    public let secondLife: NativeLifeTimeReportParts
}

public struct NativeAnalyticsReport: Hashable, Sendable {
    public let covered: FinancialDateRange
    public let income: ExactQuantity?
    public let expense: ExactQuantity?
    public let difference: ExactQuantity?
    public let categories: [NativeOverviewCategory]
    public let accounts: [NativeAnalyticsAccountRow]
    public let rows: [NativeAnalyticsPeriodRow]
    public let days: [NativeOverviewDay]
    public let averageDailySpending: ExactQuantity?
    public let incomeEvents: [EntityID<LedgerEvent>]
    public let rowsAreDays: Bool
    public let comparison: NativeAnalyticsWeekComparison?
    public let estimate: NativeAnalyticsEstimate
    public let gaps: [String]
    public let missingRateRows: [FinancialReportRow]
    public var hasUndatedRecords: Bool { gaps.contains { $0.hasPrefix("report-date:") } }
    public let life: NativeLifeTimeReportParts
    public let holdsImported: Bool
    public let timeline: NativeAnalyticsSpendingTimeline
}

public enum NativeAnalyticsProjection {
    public static func calculate(_ input: NativeAnalyticsInput) throws -> NativeAnalyticsReport {
        let covered = try input.filter.period ?? input.scope.covered(today: input.today)
        let book = input.read.ledger
        let result = try report(input, period: covered, selection: input.filter.selection(in: book.spaceID))
        guard let report = result.value else {
            throw DomainValidationError.invalidState("analytics report")
        }
        let complete = report.flowTotalsComplete
        let daily = try NativeOverviewReportProjection.days(report: report, period: covered, today: input.today)
        let rowsAreDays = input.scope.range == .week && input.filter.period == nil
        return try .init(
            covered: covered,
            income: complete ? report.totals.income : nil,
            expense: complete ? report.totals.netSpending : nil,
            difference: complete ? report.totals.savings : nil,
            categories: NativeOverviewReportProjection.categories(report: report, book: book),
            accounts: accounts(report: report, book: book),
            rows: rows(report: report, input: input, covered: covered, days: rowsAreDays, daily: daily),
            days: daily, averageDailySpending: complete ? report.totals.averageDailySpending : nil,
            incomeEvents: NativeOverviewReportProjection.sources(report.rows.filter(\.income)),
            rowsAreDays: rowsAreDays,
            comparison: comparison(input),
            estimate: .init(
                rows: report.rows, income: report.totals.income, expense: report.totals.netSpending,
                currency: input.reportingCurrency),
            gaps: result.gaps,
            missingRateRows: complete
                ? [] : report.rows.filter { $0.value == nil && ($0.income || $0.expense || $0.refund) },
            life: .init(report: report),
            holdsImported: report.holdsImported,
            timeline: .init(
                isInProgress: input.filter.period == nil && input.scope.status(today: input.today) == .inProgress,
                current: report, earlier: earlier(input)))
    }

    private static func earlier(_ input: NativeAnalyticsInput) throws -> FinancialReport? {
        guard input.filter.period == nil, input.scope.status(today: input.today) != .upcoming,
            input.scope.period.start.year > 1
        else { return nil }
        return try report(
            input, period: input.scope.stepped(by: -1).period,
            selection: input.filter.selection(in: input.read.ledger.spaceID)
        ).value
    }

    private static func report(
        _ input: NativeAnalyticsInput, period: FinancialDateRange, selection: FinancialReportSelection = .init()
    ) throws -> FinancialCalculationResult<FinancialReport> {
        try NativeFinancialReport.calculate(
            read: input.read, query: input.query(period, selection), cutoff: max(input.today, period.end),
            reportingCurrency: input.reportingCurrency, rates: input.rates)
    }

    private static func accounts(report: FinancialReport, book: LedgerBook) throws -> [NativeAnalyticsAccountRow] {
        let names = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0.name) })
        let refunds = NativeLifeTimeRefunds(ledger: report.read.source.ledger)
        let rows: [(row: NativeAnalyticsAccountRow, total: ExactQuantity)] = try report.grouped(by: .account)
            .compactMap { group in
                guard case .account(let account?) = group.key, let name = names[account.id] else { return nil }
                let spending = group.rows.filter { $0.expense || $0.refund }
                guard !spending.isEmpty else { return nil }
                let row = try NativeAnalyticsAccountRow(
                    accountID: account.id, name: name,
                    expense: spending.allSatisfy { $0.value != nil } ? group.netSpending : nil,
                    isEstimated: ReportQualification.spending(group.netSpending, rows: spending),
                    events: NativeOverviewReportProjection.sources(spending),
                    life: .init(rows: spending, refunds: refunds))
                return (row, group.netSpending)
            }
        return try rows.sorted {
            let order = try $0.total.value.compared(to: $1.total.value)
            return order == .orderedSame ? $0.row.name < $1.row.name : order == .orderedDescending
        }.map(\.row)
    }

    private static func rows(
        report: FinancialReport, input: NativeAnalyticsInput, covered: FinancialDateRange, days: Bool,
        daily: [NativeOverviewDay]
    ) throws -> [NativeAnalyticsPeriodRow] {
        var buckets: [(start: FinancialDate, days: [NativeOverviewDay])] = []
        for day in daily {
            let start =
                days
                ? day.date
                : try max(
                    NativeAnalyticsScope.weekStart(of: day.date, firstWeekday: input.scope.firstWeekday), covered.start)
            if buckets.last?.start == start {
                buckets[buckets.count - 1].days.append(day)
            } else {
                buckets.append((start, [day]))
            }
        }
        return try buckets.reversed().map { bucket in
            let events = Set(bucket.days.flatMap(\.eventIDs))
            let complete = bucket.days.allSatisfy(\.complete)
            let unit = report.totals.expenses.unit
            let zero = ExactQuantity(value: .zero, unit: unit)
            let income = try bucket.days.reduce(zero) { try $0.adding($1.income) }
            let expense = try bucket.days.reduce(zero) { try $0.adding($1.netSpending) }
            let period = try FinancialDateRange(start: bucket.start, end: bucket.days[bucket.days.count - 1].date)
            return try .init(
                period: period,
                income: complete ? income : nil, expense: complete ? expense : nil,
                difference: complete ? income.subtracting(expense) : nil,
                estimate: .init(
                    rows: report.rows.filter { period.contains($0.date) }, income: income, expense: expense,
                    currency: input.reportingCurrency),
                events: events.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString })
        }
    }

    private static func comparison(_ input: NativeAnalyticsInput) throws -> NativeAnalyticsWeekComparison? {
        let status = input.scope.status(today: input.today)
        guard input.scope.range != .week, status != .upcoming, input.filter.period == nil else { return nil }
        let selection = input.filter.selection(in: input.read.ledger.spaceID)
        let covered = input.scope.period
        let last = status == .inProgress ? try input.today.adding(days: -1) : covered.end
        var start = try NativeAnalyticsScope.weekStart(of: last, firstWeekday: input.scope.firstWeekday)
        if try start.adding(days: 6) > last { start = try start.adding(days: -7) }
        let firstStart = try start.adding(days: -7)
        guard firstStart >= covered.start else { return nil }
        let first = try FinancialDateRange(start: firstStart, end: firstStart.adding(days: 6))
        let second = try FinancialDateRange(start: start, end: start.adding(days: 6))
        guard let old = try report(input, period: first, selection: selection).value,
            let new = try report(input, period: second, selection: selection).value,
            old.flowTotalsComplete, new.flowTotalsComplete,
            old.rows.contains(where: { $0.expense || $0.refund }),
            new.rows.contains(where: { $0.expense || $0.refund })
        else { return nil }
        let book = input.read.ledger
        return try .init(
            first: first, second: second, firstTotal: old.totals.netSpending, secondTotal: new.totals.netSpending,
            change: new.totals.netSpending.subtracting(old.totals.netSpending),
            contributions: contributions(
                first: NativeOverviewReportProjection.categories(report: old, book: book),
                second: NativeOverviewReportProjection.categories(report: new, book: book),
                zero: ExactQuantity(value: .zero, unit: new.totals.netSpending.unit)),
            estimates: .init(
                previous: ReportQualification.spending(old.totals.netSpending, rows: old.rows),
                current: ReportQualification.spending(new.totals.netSpending, rows: new.rows)),
            holdsImported: old.holdsImported || new.holdsImported,
            firstLife: .init(report: old), secondLife: .init(report: new)
        )
    }

    private static func contributions(
        first: [NativeOverviewCategory], second: [NativeOverviewCategory], zero: ExactQuantity
    ) throws -> [NativeAnalyticsContribution] {
        let old = Dictionary(uniqueKeysWithValues: first.map { ($0.categoryID, $0) })
        let new = Dictionary(uniqueKeysWithValues: second.map { ($0.categoryID, $0) })
        let rows: [NativeAnalyticsContribution] = try Set(old.keys).union(new.keys).compactMap { id in
            let before = old[id]?.amount ?? zero
            let after = new[id]?.amount ?? zero
            let change = try after.subtracting(before)
            guard !change.value.isZero else { return nil }
            return .init(
                categoryID: id, name: new[id]?.name ?? old[id]?.name, first: before, second: after, change: change,
                estimates: .init(previous: old[id]?.isEstimated == true, current: new[id]?.isEstimated == true),
                events: Set((old[id]?.eventIDs ?? []) + (new[id]?.eventIDs ?? []))
                    .sorted { $0.rawValue.uuidString < $1.rawValue.uuidString })
        }
        return try rows.sorted {
            let left = try magnitude($0.change.value)
            let right = try magnitude($1.change.value)
            let order = try left.compared(to: right)
            return order == .orderedSame ? ($0.name ?? "") < ($1.name ?? "") : order == .orderedDescending
        }
    }

    private static func magnitude(_ value: ExactRational) throws -> ExactRational {
        value.isNegative ? try ExactRational.zero.subtracting(value) : value
    }
}
