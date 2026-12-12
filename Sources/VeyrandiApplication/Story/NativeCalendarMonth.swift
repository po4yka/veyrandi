import Foundation
public import VeyrandiCore

public struct NativeCalendarDay: Hashable, Sendable {
    public let date: FinancialDate
    public let spending: ExactQuantity?
    public let estimated: Bool
    public let isFuture: Bool
    public let eventIDs: [EntityID<LedgerEvent>]
    public let life: NativeLifeTimeReportParts
}

public struct NativeCalendarMonth: Hashable, Sendable {
    public let month: NativeStoryMonth
    public let leadingBlanks: Int
    public let days: [NativeCalendarDay]
    public let spending: ExactQuantity?
    public let estimated: Bool
    public let life: NativeLifeTimeReportParts
}

public enum NativeCalendarCalculation {
    public static func make(
        report: FinancialReport, month: NativeStoryMonth, today: FinancialDate, firstWeekday: Int
    ) throws -> NativeCalendarMonth {
        let refunds = NativeLifeTimeRefunds(events: report.read.source.ledger.events)
        var groups: [FinancialDate: FinancialReportGroup] = [:]
        for group in try report.grouped(by: .day) {
            if case .day(let day) = group.key { groups[day] = group }
        }
        let spending = groups.mapValues { group -> ExactQuantity? in
            let relevant = group.rows.filter { $0.expense || $0.refund }
            return relevant.allSatisfy { $0.value != nil } ? group.netSpending : nil
        }
        let zero = ExactQuantity(value: .zero, unit: report.totals.netSpending.unit)
        let events = Dictionary(
            grouping: report.read.source.ledger.events.filter { $0.metadata.state.isActive },
            by: { $0.dates.financialDate })
        let start = try month.first
        let length = start.days(to: try month.last) + 1
        let days = try (0..<length).map { offset -> NativeCalendarDay in
            let date = try start.adding(days: offset)
            let future = date > today
            let ordered = (events[date] ?? []).sorted {
                ($0.dates.recordedAt, $0.id.rawValue.uuidString) < ($1.dates.recordedAt, $1.id.rawValue.uuidString)
            }
            let value: ExactQuantity? = future ? nil : (spending[date] ?? zero)
            let rows = groups[date]?.rows ?? []
            return .init(
                date: date, spending: value, estimated: try NativeOverviewQualification.spending(value, rows: rows),
                isFuture: future, eventIDs: ordered.map(\.id),
                life: NativeLifeTimeReportParts(rows: future ? [] : rows, refunds: refunds))
        }
        let blanks = (NativeStoryMonth.weekday(of: start) - firstWeekday + 7) % 7
        let rows = report.rows.filter { $0.date <= today && ($0.expense || $0.refund) }
        let covered = days.filter { !$0.isFuture }
        let total = try covered.reduce(Optional(zero)) { subtotal, day -> ExactQuantity? in
            guard let subtotal, let amount = day.spending else { return nil }
            return try subtotal.adding(amount)
        }
        return .init(
            month: month, leadingBlanks: blanks, days: days, spending: covered.isEmpty ? nil : total,
            estimated: try NativeOverviewQualification.spending(total, rows: rows),
            life: NativeLifeTimeReportParts(rows: rows, refunds: refunds))
    }
}
