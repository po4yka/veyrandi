public import VeyrandiCore

public struct NativeChargeCourse: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case past, open, skipped, planned }

    public struct Charge: Hashable, Sendable {
        public let date: FinancialDate
        public let amount: Money?
        public let kind: Kind
        public let isEstimate: Bool
        public let status: NativeOccurrenceStatus?

        public init(
            date: FinancialDate, amount: Money?, kind: Kind, isEstimate: Bool = false,
            status: NativeOccurrenceStatus? = nil
        ) {
            self.date = date; self.amount = amount; self.kind = kind; self.isEstimate = isEstimate
            self.status = status
        }
    }

    static let pastLimit = 5
    static let plannedLimit = 6
    static let reach = 1100

    public let past: [Charge]
    public let planned: [Charge]
    public let today: FinancialDate

    public init(past: [Charge], planned: [Charge], today: FinancialDate) {
        self.past = past.suffix(Self.pastLimit); self.planned = Array(planned.prefix(Self.plannedLimit))
        self.today = today
    }

    public var cycle: (passed: Int, whole: Int)? {
        let next = planned.filter { $0.kind == .planned }.map(\.date)
        guard let first = next.first else { return nil }
        if let last = past.last(where: { $0.kind != .skipped }) {
            return (last.date.days(to: today), max(1, last.date.days(to: first)))
        }
        guard let second = next.first(where: { $0 > first }) else { return nil }
        let whole = max(1, first.days(to: second))
        return (max(0, whole - today.days(to: first)), whole)
    }

    public var period: (start: FinancialDate, end: FinancialDate) {
        let dates = (past + planned).map(\.date) + [today]
        return (dates.min() ?? today, dates.max() ?? today)
    }

    static func evaluate(
        _ plan: SubscriptionPlan, unpaid: Set<FinancialDate>?, on today: FinancialDate
    ) throws -> Self {
        let start = max(plan.horizon.start, try today.adding(days: -reach))
        let end = min(plan.horizon.end, try today.adding(days: reach))
        var dates = start <= end ? try plan.chargeDates(in: .init(start: start, end: end)) : []
        let needed = dates.contains { $0 <= today } ? 1 : 2
        while dates.count(where: { $0 > today }) < needed,
            let next = try NativeSubscriptionStatus.nextCharge(plan, after: max(end, dates.last ?? end))
        {
            dates.append(next)
        }
        let charges = dates.map { date in
            let charge = plan.terms(on: date)?.charge
            let isOpen = unpaid?.contains(date) ?? (date == today)
            return Charge(
                date: date, amount: charge?.target,
                kind: date > today || date == today && isOpen ? .planned : isOpen ? .open : .past,
                isEstimate: charge.map { $0.low ?? $0.target != $0.target || $0.high ?? $0.target != $0.target }
                    ?? false)
        }
        return .init(
            past: charges.filter { $0.kind != .planned }, planned: charges.filter { $0.kind == .planned }, today: today)
    }

    static func evaluate(in book: LedgerBook, on today: FinancialDate) throws -> [EntityID<RepeatingPayment>: Self] {
        let window = try FinancialDateRange(start: today.adding(days: -reach), end: today.adding(days: reach))
        let found = try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: today)
        return Dictionary(grouping: found, by: \.plan).mapValues { values in
            let charges = values.map { value in
                Charge(
                    date: value.dueDate, amount: value.amount, kind: kind(value, on: today),
                    isEstimate: value.isEstimate, status: value.status)
            }
            let isAhead: (Charge) -> Bool = { $0.date > today || $0.date == today && $0.kind == .planned }
            return .init(past: charges.filter { !isAhead($0) }, planned: charges.filter(isAhead), today: today)
        }
    }

    private static func kind(_ value: NativeOccurrence, on today: FinancialDate) -> Kind {
        if value.status == .skipped { return .skipped }
        if !value.isOpen { return .past }
        return value.dueDate < today ? .open : .planned
    }
}

extension NativeChargeCourse {
    public static func value(
        _ plan: SubscriptionPlan, book: LedgerBook? = nil, on today: FinancialDate
    ) -> Self? {
        do {
            let unpaid = try book.map { try NativeSubscriptionPayment.unpaidDays(plan, book: $0, on: today) }
            return try evaluate(plan, unpaid: unpaid, on: today)
        } catch { return nil }
    }

    public static func courses(
        in book: LedgerBook?, on today: FinancialDate?
    ) -> [EntityID<RepeatingPayment>: Self] {
        guard let book, let today else { return [:] }
        do { return try evaluate(in: book, on: today) } catch { return [:] }
    }
}
