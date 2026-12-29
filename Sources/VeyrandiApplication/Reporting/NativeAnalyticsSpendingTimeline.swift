import Foundation
public import VeyrandiCore

public struct NativeAnalyticsSpendingDay: Hashable, Sendable {
    public let date: FinancialDate
    public let amount: ExactQuantity
    public let isConverted: Bool
    public let missingRates: Set<Currency>
    public let life: NativeLifeTimeReportParts
}

struct NativeAnalyticsSpendingTrail: Hashable, Sendable {
    let categoryID: EntityID<VeyrandiCore.Category>?
    let days: [NativeAnalyticsSpendingDay]
}

public struct NativeAnalyticsSpendingSum: Hashable, Sendable {
    public let period: FinancialDateRange
    public let amount: ExactQuantity?
    public let isEstimated: Bool
    public let missingRates: [Currency]
    public let days: [NativeAnalyticsSpendingDay]

    public var life: NativeLifeTimeReportParts {
        .init(
            parts: days.flatMap(\.life.parts), incomeComplete: true,
            expenseComplete: days.allSatisfy(\.life.expenseComplete))
    }
}

public struct NativeAnalyticsSpendingTrails: Hashable, Sendable {
    private let period: FinancialDateRange
    private let trails: [NativeAnalyticsSpendingTrail]
    private let zero: ExactQuantity

    init(report: FinancialReport) throws {
        period = report.query.period
        zero = ExactQuantity(value: .zero, unit: report.totals.netSpending.unit)
        let refunds = NativeLifeTimeRefunds(ledger: report.read.source.ledger)
        let currency = report.read.source.context.reportingCurrency
        let none = zero
        trails = try Dictionary(grouping: report.rows.filter { $0.expense || $0.refund }) { $0.category?.id }
            .map { category, rows in
                let days = try Dictionary(grouping: rows, by: \.date).map { date, rows in
                    try NativeAnalyticsSpendingDay(
                        date: date,
                        amount: rows.reduce(none) { sum, row in
                            guard let value = row.value else { return sum }
                            let spent = try row.expense ? sum.adding(value) : sum
                            return try row.refund ? spent.subtracting(value) : spent
                        },
                        isConverted: ReportQualification.usesConversion(rows, currency: currency),
                        missingRates: Set(rows.filter { $0.value == nil }.map(\.original.currency)),
                        life: .init(rows: rows, refunds: refunds))
                }
                return .init(categoryID: category, days: days.sorted { $0.date < $1.date })
            }
            .sorted { ($0.categoryID?.rawValue.uuidString ?? "") < ($1.categoryID?.rawValue.uuidString ?? "") }
    }

    public var span: Int { period.start.days(to: period.end) + 1 }

    func categories(through offset: Int? = nil) throws -> Set<EntityID<VeyrandiCore.Category>?> {
        let end = try day(offset)
        return Set(trails.filter { $0.days.contains { $0.date <= end } }.map(\.categoryID))
    }

    public func lines<Value>(
        over limit: Int, none: Value, value: (NativeAnalyticsSpendingDay) -> Value?
    ) -> [EntityID<VeyrandiCore.Category>?: [Value]]? {
        var lines: [EntityID<VeyrandiCore.Category>?: [Value]] = [:]
        for trail in trails {
            var line = [Value](repeating: none, count: min(limit, span))
            for day in trail.days {
                let offset = period.start.days(to: day.date)
                guard line.indices.contains(offset) else { break }
                guard let shown = value(day) else { return nil }
                line[offset] = shown
            }
            lines[trail.categoryID] = line
        }
        return lines
    }

    public func sum(
        of categories: Set<EntityID<VeyrandiCore.Category>?>? = nil, through offset: Int? = nil
    ) throws -> NativeAnalyticsSpendingSum {
        let end = try day(offset)
        let days = trails.filter { categories?.contains($0.categoryID) ?? true }
            .flatMap { $0.days.prefix { $0.date <= end } }
        let missing = days.reduce(into: Set<Currency>()) { $0.formUnion($1.missingRates) }
        let amount = try days.reduce(zero) { try $0.adding($1.amount) }
        return try .init(
            period: .init(start: period.start, end: end), amount: missing.isEmpty ? amount : nil,
            isEstimated: days.contains(where: \.isConverted) || ReportQualification.wasRounded(amount),
            missingRates: missing.sorted { $0.code < $1.code }, days: days)
    }

    private func day(_ offset: Int?) throws -> FinancialDate {
        try period.start.adding(days: min(max(offset ?? .max, 0), span - 1))
    }
}

public struct NativeAnalyticsSpendingStanding: Hashable, Sendable {
    public let current: NativeAnalyticsSpendingSum
    public let earlier: NativeAnalyticsSpendingSum?
    public let change: ExactQuantity?

    public var changeEstimated: Bool { current.isEstimated || earlier?.isEstimated == true }
    public var missingRates: [Currency] {
        Set(current.missingRates + (earlier?.missingRates ?? [])).sorted { $0.code < $1.code }
    }
}

public struct NativeAnalyticsSpendingTimeline: Hashable, Sendable {
    public let isInProgress: Bool
    public let period: FinancialDateRange
    public let current: NativeAnalyticsSpendingTrails
    public let earlier: NativeAnalyticsSpendingTrails?
    public let stopped: [NativeOverviewCategory]

    init(isInProgress: Bool, current: FinancialReport, earlier: FinancialReport?) throws {
        self.isInProgress = isInProgress
        period = current.query.period
        let now = try NativeAnalyticsSpendingTrails(report: current)
        self.current = now
        guard let earlier else {
            (self.earlier, stopped) = (nil, [])
            return
        }
        let before = try NativeAnalyticsSpendingTrails(report: earlier)
        let spent = try before.categories(through: now.span - 1)
        let continued = try now.categories()
        self.earlier = spent.isEmpty ? nil : before
        stopped = try NativeOverviewReportProjection.categories(
            report: earlier, book: earlier.read.source.ledger
        ).filter { spent.contains($0.categoryID) && !continued.contains($0.categoryID) }
    }

    public func standing(
        of categories: Set<EntityID<VeyrandiCore.Category>?>? = nil, through offset: Int? = nil
    ) throws -> NativeAnalyticsSpendingStanding {
        let offset = min(offset ?? .max, current.span - 1)
        let now = try current.sum(of: categories, through: offset)
        let before = try earlier?.sum(of: categories, through: offset)
        let change = try now.amount.flatMap { value in try before?.amount.map { try value.subtracting($0) } }
        return .init(current: now, earlier: before, change: change)
    }
}
