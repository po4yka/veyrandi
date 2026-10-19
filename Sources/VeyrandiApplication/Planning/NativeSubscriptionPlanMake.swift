import Foundation
public import VeyrandiCore

extension NativeSubscriptionPlan {
    /// The 12 calendar months after the month of today (both mockups: `SC_MONTHS`, `fcMonths`).
    public static func window(after today: FinancialDate) throws -> FinancialDateRange {
        let first = try firstDay(ofMonthAt: 1, from: today)
        let last = try firstDay(ofMonthAt: 13, from: today).adding(days: -1)
        return try FinancialDateRange(start: first, end: last)
    }

    /// Builds the plan of the active subscriptions. A subscription whose price terms in the window are all in the
    /// plot currency enters the plot (a term that ended before the window does not count); any other is listed with
    /// its original amount and stays out of the total, because no conversion is invented. `reportingCurrency` is
    /// the currency of the person; without one the first active plan decides.
    public static func make(
        plans: [SubscriptionPlan], today: FinancialDate, reportingCurrency: Currency?
    ) throws -> NativeSubscriptionPlan {
        let range = try Self.window(after: today)
        let active = plans.filter { $0.subscription.metadata.state.isActive }
        guard !active.isEmpty, let currency = reportingCurrency ?? active.first?.reportingCurrency else {
            return .init(
                window: range, currency: nil, months: [], rows: [], otherCurrency: [], gaps: [], endsOn: nil,
                total: nil, chargeCount: 0, averageMonth: nil, peak: nil, radial: .needsThree(have: 0))
        }
        var plotted: [NativeSubscriptionExpansion] = []
        var other: [NativeSubscriptionOtherCurrencyRow] = []
        for plan in active {
            let expansion = try NativeSubscriptionExpansion(plan: plan, window: range)
            guard !expansion.charges.isEmpty || !expansion.gaps.isEmpty else { continue }
            if expansion.currencies.allSatisfy({ $0 == currency }) {
                plotted.append(expansion)
            } else {
                other.append(try expansion.otherCurrencyRow())
            }
        }
        return try assemble(plotted: plotted, other: other, window: range, currency: currency)
    }

    private static func assemble(
        plotted: [NativeSubscriptionExpansion], other: [NativeSubscriptionOtherCurrencyRow],
        window: FinancialDateRange, currency: Currency
    ) throws -> NativeSubscriptionPlan {
        let byMonth = try planMonths(of: plotted, in: window, currency: currency)
        let total = try byMonth.reduce(Money(.zero, currency: currency)) { try $0.adding($1.total) }
        let bySubscription = try planRows(of: plotted, window: window, currency: currency)
        return .init(
            window: window, currency: currency, months: byMonth, rows: bySubscription,
            otherCurrency: other.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending },
            gaps: plotted.flatMap(\.gaps).sorted { $0.date < $1.date }, endsOn: planEnd(of: bySubscription),
            total: total, chargeCount: plotted.reduce(0) { $0 + $1.charges.count },
            averageMonth: try MoneyCalculations.quotient(total, by: ExactDecimal(integer: 12)),
            peak: planPeak(of: byMonth),
            radial: bySubscription.count >= 3 ? .available : .needsThree(have: bySubscription.count))
    }

    /// The plan as a whole ends inside the window only when every plotted subscription does.
    private static func planEnd(of rows: [NativeSubscriptionPlanRow]) -> FinancialDate? {
        rows.allSatisfy { $0.endsOn != nil } ? rows.compactMap(\.endsOn).max() : nil
    }

    static func firstDay(ofMonthAt offset: Int, from reference: FinancialDate) throws -> FinancialDate {
        let index = reference.year * 12 + reference.month - 1 + offset
        return try FinancialDate(year: index / 12, month: index % 12 + 1, day: 1)
    }

    private static func planMonths(
        of expansions: [NativeSubscriptionExpansion], in window: FinancialDateRange, currency: Currency
    ) throws -> [NativeSubscriptionPlanMonth] {
        let charges = expansions.flatMap(\.charges)
        let gaps = expansions.flatMap(\.gaps)
        return try (0..<12).map { offset in
            let start = try firstDay(ofMonthAt: offset, from: window.start)
            let end = try firstDay(ofMonthAt: offset + 1, from: window.start).adding(days: -1)
            let inMonth = charges.filter { start <= $0.date && $0.date <= end }.sorted(by: byDate)
            let total = try inMonth.reduce(Money(.zero, currency: currency)) { try $0.adding($1.amount) }
            return .init(
                start: start, end: end, total: total, charges: inMonth,
                hasGap: gaps.contains { start <= $0.date && $0.date <= end })
        }
    }

    private static func byDate(_ lhs: NativeSubscriptionCharge, _ rhs: NativeSubscriptionCharge) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.name != rhs.name { return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending }
        return lhs.subscriptionID.rawValue.uuidString < rhs.subscriptionID.rawValue.uuidString
    }

    /// Rows largest first. The whole percents use the largest remainder over the ranked rows, so they add up to
    /// 100; the exact ratio stays for the detail.
    private static func planRows(
        of expansions: [NativeSubscriptionExpansion], window: FinancialDateRange, currency: Currency
    ) throws -> [NativeSubscriptionPlanRow] {
        let ranked = try expansions.map { ($0, try $0.total(in: currency)) }.sorted { lhs, rhs in
            if lhs.1.amount != rhs.1.amount { return lhs.1.amount > rhs.1.amount }
            if lhs.0.name != rhs.0.name { return lhs.0.name.localizedStandardCompare(rhs.0.name) == .orderedAscending }
            return lhs.0.subscriptionID.rawValue.uuidString < rhs.0.subscriptionID.rawValue.uuidString
        }
        let weights = ranked.map { ExactRational($0.1.amount) }
        let grand = try weights.reduce(ExactRational.zero) { try $0.adding($1) }
        let percents = try NativeOverviewShares.allocate(weights, scale: 0)
        return try ranked.indices.map { index in
            let (expansion, total) = ranked[index]
            let priced = !expansion.charges.isEmpty
            let share = try share(of: weights[index], in: grand, priced: priced)
            return .init(
                subscriptionID: expansion.subscriptionID, name: expansion.name, total: total,
                chargeCount: expansion.charges.count, firstCharge: expansion.charges.first?.date,
                lastCharge: expansion.charges.last?.date, share: share,
                percent: priced ? percents.flatMap { Int($0[index].canonicalString) } : nil, charges: expansion.charges,
                priceChanges: expansion.priceChanges, endsOn: expansion.end < window.end ? expansion.end : nil,
                hasGap: !expansion.gaps.isEmpty)
        }
    }

    /// The exact ratio of one row. A row without any priced charge has none, because an unknown price is not a
    /// zero share; a priced row of a plan that costs nothing has a share of zero, a valid zero.
    private static func share(
        of weight: ExactRational, in grand: ExactRational, priced: Bool
    ) throws -> ExactRational? {
        guard priced else { return nil }
        guard grand.isPositive else { return .zero }
        return try weight.divided(by: grand)
    }

    private static func planPeak(of months: [NativeSubscriptionPlanMonth]) -> NativeSubscriptionMonthPeak? {
        guard let largest = months.map(\.total.amount).max(), largest.isPositive else { return nil }
        let top = months.filter { $0.total.amount == largest }
        guard let first = top.first else { return nil }
        if top.count == months.count { return .sameEachMonth }
        return top.count > 1 ? .tied(count: top.count, amount: first.total) : .largest(first)
    }
}
