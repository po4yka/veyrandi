import Foundation
import VeyrandiCore

struct NativeCategorySpending {
    let rows: [FinancialReportRow]
    let zero: ExactQuantity
    let refunds: NativeLifeTimeRefunds

    var events: [EntityID<LedgerEvent>] { NativeOverviewReportProjection.sources(rows) }
    var life: NativeLifeTimeReportParts { .init(rows: rows, refunds: refunds) }

    func inside(_ period: FinancialDateRange) -> Self { only { period.contains($0.date) } }

    func isEstimated(_ amount: ExactQuantity?) throws -> Bool {
        try ReportQualification.spending(amount, rows: rows)
    }

    func amount() throws -> ExactQuantity? {
        var total = zero
        for row in rows {
            guard let value = row.value else { return nil }
            total = try row.refund ? total.subtracting(value) : total.adding(value)
        }
        return total
    }

    func levels(over period: FinancialDateRange) throws -> [ExactQuantity]? {
        let days = Dictionary(grouping: rows, by: \.date)
        var total = zero
        var result: [ExactQuantity] = []
        for offset in 0...period.start.days(to: period.end) {
            if let rows = try days[period.start.adding(days: offset)] {
                guard let amount = try Self(rows: rows, zero: zero, refunds: refunds).amount() else { return nil }
                total = try total.adding(amount)
            }
            result.append(total)
        }
        return result
    }

    func parts(in book: LedgerBook) throws -> [NativeCategoryHistory.Part] {
        guard rows.allSatisfy({ $0.value != nil }) else { return [] }
        let named = try namedParts(in: book.catalog)
        return try named.count > 1 ? named : repeatingParts(in: book.planning)
    }

    private func only(_ keep: (FinancialReportRow) -> Bool) -> Self {
        .init(rows: rows.filter(keep), zero: zero, refunds: refunds)
    }

    private func part(_ kind: NativeCategoryPartKind) throws -> NativeCategoryHistory.Part? {
        guard !rows.isEmpty, let amount = try amount() else { return nil }
        return try .init(kind: kind, amount: amount, isEstimated: isEstimated(amount), events: events, life: life)
    }

    private func namedParts(in catalog: LedgerCatalog) throws -> [NativeCategoryHistory.Part] {
        let payees = Dictionary(catalog.counterparties.map { ($0.id, $0.name) }) { first, _ in first }
        let places = Dictionary(catalog.places.map { ($0.id, $0.name) }) { first, _ in first }
        let name = { (row: FinancialReportRow) in
            row.counterparty.flatMap { payees[$0.id] } ?? row.place.flatMap { places[$0.id] }
        }
        let names = Set(rows.compactMap(name)).sorted()
        let ranked = try names.compactMap { own in
            try only { name($0) == own }.part(.named(own)).map { (name: own, part: $0) }
        }.sorted { try $0.part.amount.value.compared(to: $1.part.amount.value) == .orderedDescending }
        let shown = ranked.count > 6 ? ranked.prefix(5) : ranked[...]
        let kept = Set(shown.map(\.name))
        let rest = try only { name($0).map { !kept.contains($0) } ?? true }.part(.other)
        return shown.map(\.part) + [rest].compactMap(\.self)
    }

    private func repeatingParts(in planning: PlanningCatalog) throws -> [NativeCategoryHistory.Part] {
        let components = Set(
            planning.repeatingPayments.flatMap(\.coverage).map(\.actualComponent.id)
                + planning.subscriptions.flatMap(\.actualLinks).map(\.actual.id))
        let events = Set(
            planning.repeatingPayments.flatMap(\.occurrences).compactMap { occurrence in
                if case .actual(let event) = occurrence.outcome { return event.id }
                return nil
            })
        let repeats = { (row: FinancialReportRow) in
            components.contains(row.component.id) || events.contains(row.event.id)
        }
        guard let repeating = try only(repeats).part(.repeating),
            let single = try only({ !repeats($0) }).part(.single)
        else { return [] }
        return [repeating, single]
    }
}
