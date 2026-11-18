import Foundation
public import VeyrandiCore

/// The facts of one month for the story page. Each value comes from one report; nothing is invented.
public struct NativeMonthStory: Hashable, Sendable {
    /// Seven days of the month, counted from its first day.
    public struct Week: Hashable, Sendable {
        public let firstDay: Int
        public let lastDay: Int
        public let spending: ExactQuantity
        /// False when the week starts after the last covered day.
        public let covered: Bool
        /// The expense and refund records of these days: the records that the spending counts.
        public let records: Set<EntityID<LedgerEvent>>
    }

    public let period: FinancialDateRange
    public let income: ExactQuantity
    public let spending: ExactQuantity
    public let incomeRecords: Int
    public let spendingRecords: Int
    /// The categories by net spending, largest first. Empty when a figure is incomplete.
    public let categories: [NativeOverviewCategory]
    public let weeks: [Week]
    /// False when a missing rate leaves an income, expense, or refund row without a value.
    public let isComplete: Bool

    /// The days of the month that the report covers, up to today, and the days of the whole calendar month.
    public let coveredDays: Int
    public let monthDays: Int

    public var hasRecords: Bool { incomeRecords + spendingRecords > 0 }
    /// The days of the month after the covered ones; zero for a past month.
    public var daysLeft: Int { monthDays - coveredDays }
    public var topCategory: NativeOverviewCategory? { categories.first }

    /// The covered week with the largest positive spending. The first one wins a tie.
    public var busiestWeek: Week? {
        var best: Week?
        for week in weeks where week.covered && week.spending.value.isPositive {
            if let current = best {
                if (try? week.spending.value.compared(to: current.spending.value)) == .orderedDescending { best = week }
            } else {
                best = week
            }
        }
        return best
    }
}

/// Builds the story facts from a report of one month.
public enum NativeMonthStoryCalculation {
    public static func make(report: FinancialReport, today: FinancialDate) throws -> NativeMonthStory {
        let period = report.query.period
        let flowRows = report.rows.filter { $0.income || $0.expense || $0.refund }
        let incomeRecords = Set(flowRows.filter(\.income).map(\.event.id)).count
        let spendingRecords = Set(flowRows.filter { $0.expense || $0.refund }.map(\.event.id)).count
        let complete = report.flowTotalsComplete
        let categories =
            complete
            ? try NativeOverviewReportProjection.categories(report: report, book: report.read.source.ledger) : []
        let byDay = Dictionary(
            uniqueKeysWithValues: try report.grouped(by: .day).compactMap { group -> (FinancialDate, ExactQuantity)? in
                if case .day(let day) = group.key { return (day, group.netSpending) }
                return nil
            })
        let unit = report.totals.netSpending.unit
        var weeks: [NativeMonthStory.Week] = []
        var first = 1
        let length = period.start.days(to: period.end) + 1
        while first <= length {
            let last = min(first + 6, length)
            var sum = ExactQuantity(value: .zero, unit: unit)
            for offset in (first - 1)..<last {
                if let value = byDay[try period.start.adding(days: offset)] { sum = try sum.adding(value) }
            }
            let start = try period.start.adding(days: first - 1)
            let end = try period.start.adding(days: last - 1)
            let records = Set(
                flowRows.filter { ($0.expense || $0.refund) && $0.date >= start && $0.date <= end }.map(\.event.id))
            weeks.append(
                .init(firstDay: first, lastDay: last, spending: sum, covered: start <= today, records: records))
            first = last + 1
        }
        let monthDays =
            (28...31).last { day in
                (try? FinancialDate(year: period.start.year, month: period.start.month, day: day)) != nil
            } ?? length
        let covered = today < period.start ? 0 : period.start.days(to: min(today, period.end)) + 1
        return .init(
            period: period, income: report.totals.income, spending: report.totals.netSpending,
            incomeRecords: incomeRecords, spendingRecords: spendingRecords, categories: categories, weeks: weeks,
            isComplete: complete, coveredDays: covered, monthDays: monthDays)
    }
}
