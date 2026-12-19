import Foundation
public import VeyrandiCore

public enum NativeOverviewProjection {
    public static func calculate(
        read: FinancialEngineRead, query: NativeOverviewQuery
    ) throws -> NativeOverviewSnapshot {
        let report = try report(read: read, query: query, period: query.period)
        try Task.checkCancellation()
        guard let value = report.value else { throw DomainValidationError.invalidState("overview report") }
        let week = try NativeOverviewReportProjection.week(read: read, query: query)
        try Task.checkCancellation()
        let capital = try NativeOverviewCapitalProjection.calculate(read: read, query: query, report: value)
        let goal = try firstGoal(read: read, query: query)
        let budgets = try read.ledger.planning.budgets.filter { $0.budget.metadata.state.isActive }.map {
            try NativeOverviewBudget(
                id: $0.budget.id, name: $0.budget.definition.name,
                evaluation: NativeBudgetAnalysis.evaluate($0, read: read, cutoff: query.today, rates: query.rates))
        }
        let month = try NativeOverviewMonthProjection.change(read: read, query: query)
        try Task.checkCancellation()
        var snapshot = try NativeOverviewSnapshot(
            query: query, basis: read.basis, report: report,
            incomeUsesConversion: value.rows.contains { $0.income && $0.original.currency != query.reportingCurrency },
            expenseUsesConversion: value.rows.contains {
                ($0.expense || $0.refund) && $0.original.currency != query.reportingCurrency
            },
            days: NativeOverviewReportProjection.days(report: value, period: query.period, today: query.today),
            categories: categories(report: value, book: read.ledger), week: week, capital: capital,
            upcoming: NativeOverviewUpcomingProjection.calculate(read: read, query: query),
            firstGoal: goal, budgets: budgets,
            gaps: Array(Set(report.gaps + capital.gaps + (goal?.progress.gaps ?? []))).sorted())
        snapshot.month = month
        snapshot.left = NativeOverviewMonthProjection.left(read: read, query: query, budgets: budgets)
        return snapshot
    }

    public static func categories(report: FinancialReport, book: LedgerBook) throws -> [NativeOverviewCategory] {
        try NativeOverviewReportProjection.categories(report: report, book: book)
    }

    public static func categories(
        on day: FinancialDate, read: FinancialEngineRead, query: NativeOverviewQuery
    ) throws -> [NativeOverviewCategory] {
        guard query.period.contains(day), day <= query.today else {
            throw DomainValidationError.outOfRange("overview day")
        }
        let calculated = try report(read: read, query: query, period: .init(start: day, end: day))
        guard let value = calculated.value else { throw DomainValidationError.invalidState("overview day report") }
        return try categories(report: value, book: read.ledger)
    }

    public static func chartCategories(_ categories: [NativeOverviewCategory]) throws -> [NativeOverviewCategory] {
        guard categories.count > 5 else { return categories }
        let tail = Array(categories.dropFirst(4))
        let amount = try tail.dropFirst().reduce(tail[0].amount) { try $0.adding($1.amount) }
        let other = NativeOverviewCategory(
            categoryID: nil, isOther: true, name: nil, amount: amount, share: nil,
            percent: nil, compactPercent: nil,
            eventIDs: Set(tail.flatMap(\.eventIDs)).sorted { $0.rawValue.uuidString < $1.rawValue.uuidString },
            complete: tail.allSatisfy(\.complete), isEstimated: tail.contains(where: \.isEstimated))
        let grouped = Array(categories.prefix(4)) + [other]
        let weights = grouped.map(\.amount.value)
        let complete = grouped.allSatisfy(\.complete)
        let full = try complete ? PercentageAllocation.allocate(weights, scale: 2) : nil
        let compact = try complete ? PercentageAllocation.allocate(weights, scale: 0) : nil
        let total = try weights.reduce(ExactRational.zero) { try $0.adding($1) }
        return try grouped.enumerated().map { index, item in
            try .init(
                categoryID: item.categoryID, isOther: item.isOther, name: item.name, amount: item.amount,
                share: compact == nil ? nil : item.amount.value.divided(by: total),
                percent: full?[index], compactPercent: compact?[index], eventIDs: item.eventIDs,
                complete: item.complete, isEstimated: item.isEstimated, icon: item.icon,
                color: item.color)
        }
    }

    public static func report(
        read: FinancialEngineRead, query: NativeOverviewQuery, period: FinancialDateRange
    ) throws -> FinancialCalculationResult<FinancialReport> {
        var selection = FinancialReportSelection()
        selection.includesImported = query.includesImported
        return try NativeFinancialReport.calculate(
            read: read, query: .init(period: period, selection: selection), cutoff: query.today,
            reportingCurrency: query.reportingCurrency, rates: query.rates)
    }

    private static func firstGoal(read: FinancialEngineRead, query: NativeOverviewQuery) throws -> NativeOverviewGoal? {
        guard let goal = read.ledger.planning.goals.first(where: { $0.metadata.state.isActive }) else {
            return nil
        }
        let evaluation = try NativeGoalAnalysis.evaluate(
            goalID: goal.id, read: read, cutoff: query.today, rates: query.rates)
        return .init(
            goalID: goal.id, name: evaluation.source.target.name,
            progress: evaluation.progress, compactPercent: try evaluation.compactPercent(),
            isEstimated: evaluation.isEstimated)
    }
}
