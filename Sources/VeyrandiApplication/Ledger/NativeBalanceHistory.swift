import Foundation
public import VeyrandiCore

public struct NativeBalanceHistoryPoint: Hashable, Sendable, Identifiable {
    public let day: FinancialDate
    public let balance: Money
    public let isCurrent: Bool
    public var id: FinancialDate { day }

    public init(day: FinancialDate, balance: Money, isCurrent: Bool) {
        self.day = day
        self.balance = balance
        self.isCurrent = isCurrent
    }

    public var plotted: Double { NSDecimalNumber(decimal: balance.amount.decimalValue).doubleValue }
}

public struct NativeBalanceHistory: Hashable, Sendable {
    public struct Row: Hashable, Sendable {
        public let day: FinancialDate
        public let balance: Money
    }

    public enum State: Hashable, Sendable {
        case history
        case noHistory
    }

    public let points: [NativeBalanceHistoryPoint]
    public let opening: Row?
    public let lowest: Row?
    public let latest: Row?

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

    public var hasNegativeBalance: Bool { lowest?.balance.isNegative ?? false }

    public var currency: Currency? { points.first?.balance.currency }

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
