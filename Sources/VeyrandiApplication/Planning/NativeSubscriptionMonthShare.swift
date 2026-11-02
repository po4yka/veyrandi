public import VeyrandiCore

/// The planned average month of the subscriptions against the recorded spending and income of the month of today
/// (DESIGN.md section 5, share of the month). Each row is one share on a share track with a whole percent; the exact
/// ratio stays in the row. A base that is zero, negative, or unavailable has no row, because no share of it exists.
public struct NativeSubscriptionMonthShare: Hashable, Sendable {
    public enum Base: Hashable, Sendable { case spending, income }

    public struct Row: Hashable, Sendable, Identifiable {
        public let base: Base
        /// The planned average month, exact.
        public let part: ExactQuantity
        /// The recorded net spending or income of the month, exact, in the currency of the part.
        public let total: ExactQuantity
        /// The base comes from a converted report, so its amount is an estimate.
        public let totalIsEstimated: Bool
        public let ratio: ExactRational
        /// The whole percent of the ratio, half even. The spoken value is the shown value.
        public let percent: ExactDecimal

        public var id: Base { base }
    }

    /// The first day of the month of today.
    public let month: FinancialDate
    public let rows: [Row]

    /// The shares of `averageMonth` in the given bases; `nil` when no base has a row. A base in another unit than the
    /// average has no row.
    public static func make(
        averageMonth: ExactQuantity, spending: ExactQuantity?, income: ExactQuantity?, month: FinancialDate,
        baseIsEstimated: Bool = false
    ) throws -> NativeSubscriptionMonthShare? {
        let candidates: [(Base, ExactQuantity?)] = [(.spending, spending), (.income, income)]
        let rows = try candidates.compactMap { base, total -> Row? in
            guard let total, total.unit == averageMonth.unit, total.value.isPositive else { return nil }
            let ratio = try averageMonth.value.divided(by: total.value)
            let percent = try ratio.multiplied(by: ExactRational(ExactDecimal(integer: 100)))
                .quantized(using: DecimalQuantization(scale: 0)).value
            return Row(
                base: base, part: averageMonth, total: total, totalIsEstimated: baseIsEstimated, ratio: ratio,
                percent: percent)
        }
        return rows.isEmpty ? nil : NativeSubscriptionMonthShare(month: month, rows: rows)
    }

    /// The shares of the month of today, from the report of that month through today. An incomplete report has no
    /// reliable spending or income, so it gives no row; a report that cannot be calculated gives none either.
    public static func calculate(
        read: FinancialEngineRead, today: FinancialDate, currency: Currency, rates: [ExchangeRateBasis],
        averageMonth: ExactQuantity
    ) throws -> NativeSubscriptionMonthShare? {
        let first = try FinancialDate(year: today.year, month: today.month, day: 1)
        let last = try NativeSubscriptionPlan.firstDay(ofMonthAt: 1, from: today).adding(days: -1)
        let calculated = try NativeFinancialReport.calculate(
            read: read, query: .init(period: FinancialDateRange(start: first, end: last)), cutoff: today,
            reportingCurrency: currency, rates: rates)
        guard let report = calculated.value, report.flowTotalsComplete else { return nil }
        return try make(
            averageMonth: averageMonth, spending: report.totals.netSpending, income: report.totals.income,
            month: first, baseIsEstimated: NativeOverviewQualification.usesConversion(report.rows, currency: currency))
    }
}
