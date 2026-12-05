public import Foundation
public import VeyrandiCore

public struct NativeOverviewTripProjection: Hashable, Sendable {
    public let spent: QuantizedMoney?
    public let sourceEventIDs: Set<UUID>
    public let unavailableEventIDs: Set<UUID>
    public let uncountedEventIDs: Set<UUID>
    public let isEstimated: Bool
    public let life: NativeLifeTimeReportParts

    public static func calculate(
        trip: NativeOverviewTrip, read: FinancialEngineRead, today: FinancialDate,
        rates: [ExchangeRateBasis] = []
    ) throws -> Self {
        let events = read.ledger.events.filter {
            trip.linkedEventIDs.contains($0.id.rawValue) && $0.metadata.state.hasFinancialEffect
        }
        let missing = trip.linkedEventIDs.subtracting(events.map { $0.id.rawValue })
        let first = min(today, events.map(\.dates.financialDate).min() ?? today)
        let report = try NativeFinancialReport.calculate(
            read: read, query: .init(period: .init(start: first, end: today)),
            cutoff: today, reportingCurrency: trip.definition.budget.currency, rates: rates)
        let rows = report.value?.rows.filter { trip.linkedEventIDs.contains($0.event.id.rawValue) } ?? []
        let financial = rows.filter { $0.expense || $0.refund }
        let unconverted = financial.filter { $0.value == nil }
        var amount = ExactRational.zero
        for row in financial {
            guard let value = row.value else { continue }
            amount = try amount.adding(row.refund ? value.value.negated() : value.value)
        }
        let unavailable = missing.union(unconverted.map { $0.event.id.rawValue })
        let spent =
            try unavailable.isEmpty
            ? MoneyCalculations.quantize(
                .init(value: amount, unit: .money(trip.definition.budget.currency)),
                using: .init(scale: trip.definition.budget.currency.minorUnits)) : nil
        return .init(
            spent: spent, sourceEventIDs: Set(rows.map { $0.event.id.rawValue }), unavailableEventIDs: unavailable,
            uncountedEventIDs: Set(events.map { $0.id.rawValue }).subtracting(rows.map { $0.event.id.rawValue }),
            isEstimated: financial.contains { $0.original.currency != trip.definition.budget.currency },
            life: NativeLifeTimeReportParts(
                rows: financial, refunds: NativeLifeTimeRefunds(events: read.ledger.events)))
    }
}
