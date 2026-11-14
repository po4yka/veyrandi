public import VeyrandiCore

/// The recorded spending of a weekend window: the expense of the accepted read between its dates, through today, in
/// its category and the categories under it, in the window currency.
public struct NativeWeekendSpending: Hashable, Sendable {
    public let recorded: Money
    public let budget: Money?
    /// The budget less the recorded spending. Nil without a budget.
    public let remaining: Money?

    /// Nil when the report is not complete, for example when a conversion rate is missing. `currency` is the
    /// reporting currency; a window with a budget reads in the budget currency.
    public static func read(
        _ window: NativeWeekendWindow, read: FinancialEngineRead, today: FinancialDate, currency: Currency,
        rates: [ExchangeRateBasis] = []
    ) throws -> Self? {
        let unit = window.budget?.currency ?? currency
        var recorded = Money(.zero, currency: unit)
        if window.dates.start <= today {
            var selection = FinancialReportSelection()
            if let category = window.category {
                selection.categories = [.init(spaceID: read.basis.spaceID, id: category)]
            }
            let period = try FinancialDateRange(start: window.dates.start, end: min(window.dates.end, today))
            let calculated = try NativeFinancialReport.calculate(
                read: read, query: .init(period: period, selection: selection), cutoff: today,
                reportingCurrency: unit, rates: rates)
            guard let report = calculated.value, report.flowTotalsComplete else { return nil }
            // Refunds count against spending, as in budgets; more refunds than spending is no spending.
            let net = report.totals.netSpending
            recorded = try NativeBudgetAnalysis.displayAmount(
                net.value.isNegative ? ExactQuantity(value: .zero, unit: net.unit) : net
            ).money
        }
        let remaining = try window.budget.map { try $0.subtracting(recorded) }
        return Self(recorded: recorded, budget: window.budget, remaining: remaining)
    }
}
