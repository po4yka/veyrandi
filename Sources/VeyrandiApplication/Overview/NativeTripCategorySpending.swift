public import VeyrandiCore

public struct NativeTripCategorySpending: Hashable, Sendable {
    public struct Row: Hashable, Sendable, Identifiable {
        public let category: EntityID<VeyrandiCore.Category>
        public let planned: Money
        public let spent: Money?
        public let life: NativeLifeTimeReportParts
        public var remaining: Money? {
            guard let spent else { return nil }
            do {
                return try planned.subtracting(spent)
            } catch {
                NativeFailureLog.record("trip category remaining", error)
                return nil
            }
        }
        public var id: EntityID<VeyrandiCore.Category> { category }
    }

    public let rows: [Row]
    public let other: Money?
    public let otherLife: NativeLifeTimeReportParts
    public let planned: Money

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
        var grouped: [EntityID<VeyrandiCore.Category>?: [FinancialReportRow]] = [:]
        var unknown = !complete
        for row in rows {
            guard let value = row.value else { unknown = true; continue }
            let key = row.category.map(\.id).flatMap { planned.contains($0) ? $0 : nil }
            sums[key] = try (sums[key] ?? .zero).adding(row.refund ? value.value.negated() : value.value)
            grouped[key, default: []].append(row)
        }
        let refunds = NativeLifeTimeRefunds(events: read.ledger.events)
        func life(_ key: EntityID<VeyrandiCore.Category>?) -> NativeLifeTimeReportParts {
            NativeLifeTimeReportParts(rows: grouped[key] ?? [], refunds: refunds)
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
            result.append(
                .init(
                    category: plan.category, planned: plan.planned, spent: try money(sums[plan.category]),
                    life: life(plan.category)))
        }
        return .init(rows: result, other: try money(sums[nil]), otherLife: life(nil), planned: total)
    }
}
