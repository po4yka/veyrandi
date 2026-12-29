import Foundation
public import VeyrandiCore

public enum NativeCategoryProjection {
    private static let longestDayAxis = 62
    private static let periodsForUsual = 3

    public static func calculate(
        _ input: NativeAnalyticsInput, category: EntityID<VeyrandiCore.Category>?
    ) throws -> NativeCategoryHistory {
        let counted = try input.filter.period ?? input.scope.covered(today: input.today)
        let axis = input.filter.period ?? input.scope.period
        let spans = try earlierSpans(input, covered: counted)
        let start = spans.last?.period.start ?? counted.start
        let selection = input.filter.selection(in: input.read.ledger.spaceID)
        let result = try NativeFinancialReport.calculate(
            read: input.read, query: input.query(.init(start: start, end: counted.end), selection),
            cutoff: max(input.today, counted.end), reportingCurrency: input.reportingCurrency, rates: input.rates)
        guard let report = result.value else { throw DomainValidationError.invalidState("category history") }
        let all = NativeCategorySpending(
            rows: report.rows.filter { ($0.expense || $0.refund) && $0.category?.id == category },
            zero: .init(value: .zero, unit: report.totals.expenses.unit),
            refunds: .init(ledger: input.read.ledger))
        let current = all.inside(counted)
        let reached = max(current.rows.map(\.date).max() ?? counted.start, input.today, counted.start)
        let covered = try FinancialDateRange(start: counted.start, end: min(counted.end, reached))
        let used = spans.reversed().drop { all.inside($0.period).rows.isEmpty }.reversed()
        let earlier = try used.compactMap { try $0.figures(all) }
        return try .init(
            period: axis, covered: covered, levels: current.levels(over: covered) ?? [], life: current.life,
            steps: steps(current, covered: covered, byMonth: axis.start.days(to: axis.end) >= longestDayAxis),
            earlier: earlier,
            baseline: baseline(
                earlier, latest: spans.first?.period, current: current, scope: input.scope, covered: covered),
            parts: current.parts(in: input.read.ledger), envelope: envelope(input, category: category),
            missingRateRows: current.rows.filter { $0.value == nil },
            holdsImported: holdsImported(current.events, in: input.read.ledger))
    }

    private static func holdsImported(_ events: [EntityID<LedgerEvent>], in book: LedgerBook) -> Bool {
        let imported = Set(book.events.filter { $0.origin?.imported != nil }.map(\.id))
        return events.contains(where: imported.contains)
    }

    private struct EarlierSpan {
        let period: FinancialDateRange
        let compared: FinancialDateRange

        func figures(_ all: NativeCategorySpending) throws -> NativeCategoryHistory.Earlier? {
            guard let levels = try all.inside(period).levels(over: period) else { return nil }
            let rows = all.inside(compared)
            guard let amount = try rows.amount() else { return nil }
            return try .init(
                period: period, compared: compared, amount: amount, isEstimated: rows.isEstimated(amount),
                life: rows.life, levels: levels)
        }
    }

    private static func earlierSpans(
        _ input: NativeAnalyticsInput, covered: FinancialDateRange
    ) throws -> [EarlierSpan] {
        guard input.filter.period == nil, input.scope.status(today: input.today) != .upcoming,
            let first = try firstDay(input)
        else { return [] }
        let limit =
            switch input.scope.range {
            case .week: 8
            case .month: 6
            case .year: 3
            }
        var scope = input.scope
        var result: [EarlierSpan] = []
        while result.count < limit, first < scope.period.start {
            scope = try scope.stepped(by: -1)
            guard first <= scope.period.start else { break }
            let end = try sameDay(as: covered.end, of: input.scope, in: scope.period)
            result.append(try .init(period: scope.period, compared: .init(start: scope.period.start, end: end)))
        }
        return result
    }

    private static func sameDay(
        as day: FinancialDate, of scope: NativeAnalyticsScope, in period: FinancialDateRange
    ) throws -> FinancialDate {
        if scope.range == .year {
            let year = period.start.year
            return try .ifValid(year: year, month: day.month, day: day.day) ?? .init(year: year, month: 2, day: 28)
        }
        let offset = scope.period.start.days(to: day)
        return try period.start.adding(days: min(offset, period.start.days(to: period.end)))
    }

    private static func firstDay(_ input: NativeAnalyticsInput) throws -> FinancialDate? {
        let book = input.read.ledger
        let events = book.events.filter {
            $0.metadata.state.hasFinancialEffect && (input.includesImported || $0.origin?.imported == nil)
        }
        let openings = book.openings.filter { $0.metadata.state.hasFinancialEffect }
        return (events.map(\.dates.financialDate) + openings.map(\.date)).min()
    }

    private static func steps(
        _ current: NativeCategorySpending, covered: FinancialDateRange, byMonth: Bool
    ) throws -> [NativeCategoryHistory.Step] {
        let ranges = try current.rows.map { row in
            guard byMonth else { return try FinancialDateRange(start: row.date, end: row.date) }
            let month = try NativeStoryMonth(containing: row.date).period
            return try .init(start: max(month.start, covered.start), end: min(month.end, covered.end))
        }
        return try Set(ranges).sorted { $0.start < $1.start }.map { range in
            let rows = current.inside(range)
            let amount = try rows.amount()
            return try .init(
                period: range, amount: amount, isEstimated: rows.isEstimated(amount), events: rows.events,
                life: rows.life)
        }
    }

    private static func baseline(
        _ earlier: [NativeCategoryHistory.Earlier], latest: FinancialDateRange?, current: NativeCategorySpending,
        scope: NativeAnalyticsScope, covered: FinancialDateRange
    ) throws -> NativeCategoryHistory.Baseline? {
        guard let amount = try current.amount() else { return nil }
        let kind: NativeCategoryBaselineKind
        let used: [NativeCategoryHistory.Earlier]
        if earlier.count >= periodsForUsual {
            kind = .usual(periods: earlier.count)
            used = earlier
        } else if let last = earlier.first, last.period == latest {
            kind = .previous(last.compared)
            used = [last]
        } else {
            return nil
        }
        let axis = scope.period
        let levels = try (0...axis.start.days(to: axis.end)).map { offset in
            let day = try axis.start.adding(days: offset)
            let middle = try median(
                used.map { try $0.levels[$0.period.start.days(to: sameDay(as: day, of: scope, in: $0.period))].value })
            return ExactQuantity(value: middle, unit: amount.unit)
        }
        let level = levels[covered.start.days(to: covered.end)]
        let change = try amount.subtracting(level)
        return try .init(
            kind: kind, levels: levels, amount: level, change: change,
            isEstimated: current.isEstimated(amount) || used.contains(where: \.isEstimated)
                || ReportQualification.wasRounded(level))
    }

    static func median(_ values: [ExactRational]) throws -> ExactRational {
        let sorted = try values.sorted { try $0.compared(to: $1) == .orderedAscending }
        let middle = sorted.count / 2
        guard sorted.count.isMultiple(of: 2) else { return sorted[middle] }
        return try sorted[middle - 1].adding(sorted[middle])
            .multiplied(by: ExactRational(ExactDecimal("0.5")))
    }

    private static func envelope(
        _ input: NativeAnalyticsInput, category: EntityID<VeyrandiCore.Category>?
    ) throws -> NativeCategoryHistory.Envelope? {
        guard let category, input.filter.isEmpty, input.scope.status(today: input.today) == .inProgress else {
            return nil
        }
        for plan in input.read.ledger.planning.budgets
        where plan.budget.metadata.state.isActive && plan.budget.definition.mode == .expenseLimit {
            guard let period = NativeBudgetEnvelopeAnalysis.currentPeriod(plan, today: input.today) else { continue }
            let figures = try NativeBudgetEnvelopeAnalysis.envelopes(
                plan, period: period, read: input.read, cutoff: input.today, rates: input.rates)
            if let own = figures.first(where: { $0.categoryID == category }) {
                return .init(
                    budgetID: plan.budget.id, name: plan.budget.definition.name, figures: own,
                    lastDay: period.definition.dates.end)
            }
        }
        return nil
    }
}
