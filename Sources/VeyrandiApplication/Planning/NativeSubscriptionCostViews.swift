public import VeyrandiCore

public struct NativeSubscriptionCalendarTile: Hashable, Sendable, Identifiable {
    public let month: NativeSubscriptionPlanMonth
    public let wholeAmount: Money
    public let isAboveAverage: Bool

    public var id: String { month.id }
}

public struct NativeSubscriptionCalendar: Hashable, Sendable {
    public let tiles: [NativeSubscriptionCalendarTile]

    public static func make(plan: NativeSubscriptionPlan) throws -> NativeSubscriptionCalendar? {
        guard plan.isComplete, let total = plan.total else { return nil }
        let whole = try DecimalQuantization(scale: 0)
        let twelveMonths = ExactDecimal(integer: 1200)
        let planBase = try total.multiplied(by: ExactDecimal(integer: 115)).amount
        let tiles = try plan.months.map { month in
            NativeSubscriptionCalendarTile(
                month: month,
                wholeAmount: try MoneyCalculations.quantize(MoneyCalculations.quantity(month.total), using: whole)
                    .money,
                isAboveAverage: try month.total.multiplied(by: twelveMonths).amount > planBase)
        }
        return NativeSubscriptionCalendar(tiles: tiles)
    }
}

public struct NativeSubscriptionStreamMark: Hashable, Sendable, Identifiable {
    public enum Direction: Hashable, Sendable { case increase, decrease }

    public let day: FinancialDate
    public let price: Money
    public let direction: Direction

    public var id: FinancialDate { day }
}

public struct NativeSubscriptionStreamRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let first: FinancialDate
    public let last: FinancialDate
    public let charges: [NativeSubscriptionCharge]
    public let priceChanges: [NativeSubscriptionStreamMark]

    public var id: EntityID<Subscription> { subscriptionID }
}

public struct NativeSubscriptionStream: Hashable, Sendable {
    public let window: FinancialDateRange
    public let rows: [NativeSubscriptionStreamRow]
    public let axisMonths: [FinancialDate]

    public static func make(plan: NativeSubscriptionPlan) throws -> NativeSubscriptionStream? {
        guard plan.isComplete, plan.hasPlottedCharges else { return nil }
        let rows = try plan.rows.compactMap { row -> NativeSubscriptionStreamRow? in
            guard let first = row.firstCharge, let last = row.lastCharge else { return nil }
            let marks = try row.priceChanges.map { change in
                NativeSubscriptionStreamMark(
                    day: change.day, price: change.newPrice,
                    direction: try change.newPrice.subtracting(change.oldPrice).isNegative ? .decrease : .increase)
            }
            return NativeSubscriptionStreamRow(
                subscriptionID: row.subscriptionID, name: row.name, first: first, last: last, charges: row.charges,
                priceChanges: marks)
        }
        guard !rows.isEmpty else { return nil }
        let axis = try stride(from: 0, to: 12, by: 3).map {
            try NativeSubscriptionPlan.firstDay(ofMonthAt: $0, from: plan.window.start)
        }
        return NativeSubscriptionStream(window: plan.window, rows: rows, axisMonths: axis)
    }
}

public struct NativeSubscriptionWhatIf: Hashable, Sendable {
    public let current: Money
    public let remaining: Money
    public let saving: Money
    public let savingPerMonth: ExactQuantity
    public let remainingShare: ExactRational?
    public let isActive: Bool

    public static func make(
        plan: NativeSubscriptionPlan, excluding excluded: Set<EntityID<Subscription>>
    ) throws -> NativeSubscriptionWhatIf? {
        guard plan.isComplete, let current = plan.total, let currency = plan.currency, !plan.rows.isEmpty else {
            return nil
        }
        let left = plan.rows.filter { excluded.contains($0.subscriptionID) }
        let saving = try left.reduce(Money(.zero, currency: currency)) { try $0.adding($1.total) }
        let remaining = try current.subtracting(saving)
        let share: ExactRational? =
            try current.isPositive ? ExactRational(remaining.amount).divided(by: ExactRational(current.amount)) : nil
        return NativeSubscriptionWhatIf(
            current: current, remaining: remaining, saving: saving,
            savingPerMonth: try MoneyCalculations.quotient(saving, by: ExactDecimal(integer: 12)),
            remainingShare: share, isActive: !left.isEmpty)
    }
}

extension NativeSubscriptionPlanRow {
    public var averageMonth: ExactQuantity? {
        do {
            return try MoneyCalculations.quotient(total, by: ExactDecimal(integer: 12))
        } catch {
            NativeFailureLog.record("subscription average month", error)
            return nil
        }
    }
}
