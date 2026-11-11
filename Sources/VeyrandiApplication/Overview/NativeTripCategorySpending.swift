public import VeyrandiCore

/// The trip budget plan by category beside the spending of the linked records in each category.
public struct NativeTripCategorySpending: Hashable, Sendable {
    public struct Row: Hashable, Sendable, Identifiable {
        public let category: EntityID<VeyrandiCore.Category>
        public let planned: Money
        /// Nil when a linked record is unavailable or has no conversion.
        public let spent: Money?
        public var remaining: Money? { spent.flatMap { try? planned.subtracting($0) } }
        public var id: EntityID<VeyrandiCore.Category> { category }
    }

    /// The planned categories, in the entered order.
    public let rows: [Row]
    /// The spending of the linked records outside the planned categories, nil when unknown.
    public let other: Money?
    /// The sum of the planned amounts.
    public let planned: Money

    /// Expenses less refunds of the linked records through `today`, by category, in the trip budget currency.
    public static func read(
        trip: NativeOverviewTrip, read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis] = []
    ) throws -> Self {
        let currency = trip.definition.budget.currency
        let events = read.ledger.events.filter {
            trip.linkedEventIDs.contains($0.id.rawValue) && $0.metadata.state.hasFinancialEffect
        }
        let first = min(today, events.map(\.dates.financialDate).min() ?? today)
        let report = try NativeFinancialReport.calculate(
            read: read, query: .init(period: .init(start: first, end: today)), cutoff: today,
            reportingCurrency: currency, rates: rates)
        let complete = events.count == trip.linkedEventIDs.count && report.value != nil
        let rows = (report.value?.rows ?? []).filter {
            trip.linkedEventIDs.contains($0.event.id.rawValue) && ($0.expense || $0.refund)
        }
        let planned = Set(trip.extras.categoryPlan.map(\.category))
        var sums: [EntityID<VeyrandiCore.Category>?: ExactRational] = [:]
        var unknown = !complete
        for row in rows {
            guard let value = row.value else { unknown = true; continue }
            let key = row.category.map(\.id).flatMap { planned.contains($0) ? $0 : nil }
            sums[key] = try (sums[key] ?? .zero).adding(row.refund ? value.value.negated() : value.value)
        }
        func money(_ value: ExactRational?) throws -> Money? {
            guard !unknown else { return nil }
            return try MoneyCalculations.quantize(
                .init(value: value ?? .zero, unit: .money(currency)), using: .init(scale: currency.minorUnits)
            ).money
        }
        var total = Money(.zero, currency: currency)
        var result: [Row] = []
        for plan in trip.extras.categoryPlan {
            total = try total.adding(plan.planned)
            result.append(.init(category: plan.category, planned: plan.planned, spent: try money(sums[plan.category])))
        }
        return .init(rows: result, other: try money(sums[nil]), planned: total)
    }
}
