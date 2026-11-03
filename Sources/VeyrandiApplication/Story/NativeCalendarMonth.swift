import Foundation
public import VeyrandiCore

/// One day of the month calendar.
public struct NativeCalendarDay: Hashable, Sendable {
    public let date: FinancialDate
    /// Net spending of the day. Nil for a day after today, and when a missing rate leaves the sum incomplete.
    public let spending: ExactQuantity?
    public let isFuture: Bool
    public let eventIDs: [EntityID<LedgerEvent>]
}

/// A month grid of the records of one space.
public struct NativeCalendarMonth: Hashable, Sendable {
    public let month: NativeStoryMonth
    /// Empty cells before the first day, for the first weekday of the locale.
    public let leadingBlanks: Int
    public let days: [NativeCalendarDay]
}

public enum NativeCalendarCalculation {
    /// `report` must cover the whole month. `firstWeekday` counts as `Calendar` does (1 for Sunday).
    public static func make(
        report: FinancialReport, month: NativeStoryMonth, today: FinancialDate, firstWeekday: Int
    ) throws -> NativeCalendarMonth {
        let spending = Dictionary(
            uniqueKeysWithValues: try report.grouped(by: .day).compactMap { group -> (FinancialDate, ExactQuantity?)? in
                guard case .day(let day) = group.key else { return nil }
                let relevant = group.rows.filter { $0.income || $0.expense || $0.refund }
                return (day, relevant.allSatisfy { $0.value != nil } ? group.netSpending : nil)
            })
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
            return .init(date: date, spending: value, isFuture: future, eventIDs: ordered.map(\.id))
        }
        let blanks = (NativeStoryMonth.weekday(of: start) - firstWeekday + 7) % 7
        return .init(month: month, leadingBlanks: blanks, days: days)
    }
}
