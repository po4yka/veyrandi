import Foundation
public import VeyrandiCore

/// One day of a balance history. `balance` is the exact amount and the source of every shown and spoken text;
/// `plotted` is geometry only.
public struct NativeBalanceHistoryPoint: Hashable, Sendable, Identifiable {
    public let day: FinancialDate
    public let balance: Money
    /// In the month of today, which is the current period of the trend line (DESIGN.md section 5): the line
    /// from the last earlier day is tinted and heavier and ends with a dot.
    public let isCurrent: Bool
    public var id: FinancialDate { day }

    public init(day: FinancialDate, balance: Money, isCurrent: Bool) {
        self.day = day
        self.balance = balance
        self.isCurrent = isCurrent
    }

    /// The plot coordinate. It never becomes a shown or spoken amount.
    public var plotted: Double { NSDecimalNumber(decimal: balance.amount.decimalValue).doubleValue }
}

/// The balance of one account unit on each day from its opening date to today (DESIGN.md section 5, Records
/// and entry): a daily series in the currency of the unit with no conversion, and the rows Opening balance,
/// Lowest balance, and Latest balance. The series is the running balance of `LedgerBalance`, so its last point
/// equals `LedgerBook.balance(for:asOf:)` for today. The rows hold `Money` only; the view formats every shown and
/// spoken amount.
public struct NativeBalanceHistory: Hashable, Sendable {
    /// A dated balance, for a row of the history.
    public struct Row: Hashable, Sendable {
        public let day: FinancialDate
        public let balance: Money
    }

    public enum State: Hashable, Sendable {
        /// Two or more days of balance: the trend line and the rows.
        case history
        /// Fewer than two days: the section says that there is no balance history yet and draws no chart.
        case noHistory
    }

    /// One point for each calendar day, in date order. A day without a movement repeats the previous balance.
    public let points: [NativeBalanceHistoryPoint]
    /// The opening balance: the amount of the opening record on its opening date, which is the start of that
    /// day, before any movement dated on it. The first point is the end of that day, so it can differ.
    public let opening: Row?
    /// The lowest balance and the first day on which the series reaches it.
    public let lowest: Row?
    /// The balance on the last day, which is today.
    public let latest: Row?

    /// Points that are already built, for example the synthetic points of a preview; they are put in date order
    /// and are of one currency. The opening row is then the first point.
    public init(points: [NativeBalanceHistoryPoint]) {
        let ordered = points.sorted { $0.day < $1.day }
        self.init(ordered: ordered, opening: ordered.first.map { Row(day: $0.day, balance: $0.balance) })
    }

    private init(ordered: [NativeBalanceHistoryPoint], opening: Row?) {
        points = ordered
        self.opening = opening
        latest = ordered.last.map { Row(day: $0.day, balance: $0.balance) }
        lowest = ordered.reduce(into: Optional<NativeBalanceHistoryPoint>.none) { best, point in
            if let current = best, current.balance.amount <= point.balance.amount { return }
            best = point
        }
        .map { Row(day: $0.day, balance: $0.balance) }
    }

    public var state: State { points.count >= 2 ? .history : .noHistory }

    /// A balance of the history is below zero, so the plot must show its zero line. Zero itself is not
    /// negative.
    public var hasNegativeBalance: Bool { lowest?.balance.isNegative ?? false }

    /// The currency of the unit; `nil` without a point.
    public var currency: Currency? { points.first?.balance.currency }

    /// The history of `unit` through `today`. Trashed events and movements of other units are left out, as the
    /// ledger balance leaves them out, and so are records dated before the opening or after today. A unit
    /// without an effective opening, or one that opens after today, has no points. It throws for a unit that
    /// the book does not hold, as `LedgerBook.balance(for:asOf:)` does.
    public static func make(
        book: LedgerBook, unit: ScopedReference<AccountUnit>, today: FinancialDate
    ) throws -> NativeBalanceHistory {
        try unit.require(spaceID: book.spaceID)
        guard book.units.contains(where: { $0.id == unit.id }) else {
            throw DomainValidationError.missingReference("balance unit")
        }
        guard Set(book.events.map(\.id)).count == book.events.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let effective = book.openings.first { $0.accountUnit == unit && $0.metadata.state.hasFinancialEffect }
        guard let opening = effective, today >= opening.date else { return NativeBalanceHistory(points: []) }
        let changes = try dailyChanges(book: book, unit: unit, opening: opening, today: today)
        var balance = opening.amount
        var day = opening.date
        var points: [NativeBalanceHistoryPoint] = []
        while true {
            try Task.checkCancellation()
            if let change = changes[day] { balance = try balance.adding(change) }
            points.append(
                NativeBalanceHistoryPoint(
                    day: day, balance: balance, isCurrent: day.year == today.year && day.month == today.month))
            if day == today { break }
            day = try day.adding(days: 1)
        }
        return NativeBalanceHistory(ordered: points, opening: Row(day: opening.date, balance: opening.amount))
    }

    /// The sum of the movements of the unit on each financial day from the opening date through today.
    private static func dailyChanges(
        book: LedgerBook, unit: ScopedReference<AccountUnit>, opening: AccountOpening, today: FinancialDate
    ) throws -> [FinancialDate: Money] {
        var changes: [FinancialDate: Money] = [:]
        for event in book.events {
            try event.metadata.require(spaceID: book.spaceID)
            if case .trashed = event.metadata.state { continue }
            let date = event.dates.financialDate
            guard date >= opening.date, date <= today else { continue }
            for movement in event.movements where movement.accountUnit == unit {
                let total = changes[date] ?? Money(.zero, currency: opening.amount.currency)
                changes[date] = try total.adding(movement.amount)
            }
        }
        return changes
    }
}
