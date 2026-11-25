public import VeyrandiCore

public struct NativeSubscriptionMonthShare: Hashable, Sendable {
    public enum Base: Hashable, Sendable { case spending, income }

    public struct Row: Hashable, Sendable, Identifiable {
        public let base: Base
        public let part: ExactQuantity
        public let total: ExactQuantity
        public let totalIsEstimated: Bool
        public let ratio: ExactRational
        public let percent: ExactDecimal

        public var id: Base { base }
    }

    public let month: FinancialDate
    public let rows: [Row]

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
