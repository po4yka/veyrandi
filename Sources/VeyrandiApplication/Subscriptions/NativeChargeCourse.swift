public import VeyrandiCore

public struct NativeChargeCourse: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case past, open, skipped, planned }

    public struct Charge: Hashable, Sendable {
        public let date: FinancialDate
        public let amount: Money?
        public let kind: Kind
        public let isEstimate: Bool

        public init(date: FinancialDate, amount: Money?, kind: Kind, isEstimate: Bool = false) {
            self.date = date; self.amount = amount; self.kind = kind; self.isEstimate = isEstimate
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
        guard let next = planned.first(where: { $0.kind == .planned }) else { return nil }
        guard let last = past.last(where: { $0.kind != .skipped }) else { return (0, 1) }
        return (last.date.days(to: today), max(1, last.date.days(to: next.date)))
    }

    static func evaluate(_ plan: SubscriptionPlan, unpaid: FinancialDate?, on today: FinancialDate) throws -> Self {
        let start = max(plan.horizon.start, try today.adding(days: -reach))
        let end = min(plan.horizon.end, try today.adding(days: reach))
        var dates = start <= end ? try plan.chargeDates(in: .init(start: start, end: end)) : []
        let hasNext = dates.last.map { $0 > today } ?? false
        if !hasNext, let next = try NativeSubscriptionStatus.nextCharge(plan, after: end) { dates.append(next) }
        let charges = dates.map { date in
            let charge = plan.terms(on: date)?.charge
            return Charge(
                date: date, amount: charge?.target,
                kind: date > today ? .planned : date == unpaid ? .open : .past,
                isEstimate: charge.map { $0.low ?? $0.target != $0.target || $0.high ?? $0.target != $0.target }
                    ?? false)
        }
        return .init(
            past: charges.filter { $0.date <= today }, planned: charges.filter { $0.date > today }, today: today)
    }

    static func evaluate(in book: LedgerBook, on today: FinancialDate) throws -> [EntityID<RepeatingPayment>: Self] {
        let window = try FinancialDateRange(start: today.adding(days: -reach), end: today.adding(days: reach))
        let found = try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: today)
        return Dictionary(grouping: found, by: \.plan).mapValues { values in
            let charges = values.map { value in
                Charge(
                    date: value.dueDate, amount: value.amount, kind: kind(value, on: today),
                    isEstimate: value.isEstimate)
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
        _ plan: SubscriptionPlan, unpaid: FinancialDate? = nil, on today: FinancialDate
    ) -> Self? {
        do { return try evaluate(plan, unpaid: unpaid, on: today) } catch { return nil }
    }

    public static func courses(
        in book: LedgerBook?, on today: FinancialDate?
    ) -> [EntityID<RepeatingPayment>: Self] {
        guard let book, let today else { return [:] }
        do { return try evaluate(in: book, on: today) } catch { return [:] }
    }
}
