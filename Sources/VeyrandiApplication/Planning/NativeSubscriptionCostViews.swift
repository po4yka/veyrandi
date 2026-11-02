public import VeyrandiCore

// The projections behind the cost views of the Subscription costs page (DESIGN.md section 5, owner decisions of
// 2026-10-11 and 2026-10-14). They read the 12-month plan and keep every amount exact; a `Double` appears only in the
// views, for geometry. Every view needs a complete plan: a charge date without a price is a gap, and no view turns a
// gap into a zero.

// MARK: - Renewal calendar

/// One charge dot of a calendar tile. A charge is large when it is at least 60 percent of the largest planned charge
/// of the plan; the native rules keep no currency constant for this.
public struct NativeSubscriptionCalendarDot: Hashable, Sendable, Identifiable {
    public let charge: NativeSubscriptionCharge
    public let isLarge: Bool

    public var id: String { charge.id }
}

/// One month tile: the month with its exact total, the whole amount that the tile shows, a dot for each charge in
/// date order, and the bold flag of a month that costs clearly more than the average month.
public struct NativeSubscriptionCalendarTile: Hashable, Sendable, Identifiable {
    public let month: NativeSubscriptionPlanMonth
    /// The month total rounded once to a whole unit, half even. The exact total stays in `month`.
    public let wholeAmount: Money
    public let dots: [NativeSubscriptionCalendarDot]
    /// The month total is more than 15 percent above the average month.
    public let isBold: Bool

    public var id: String { month.id }
}

/// The renewal calendar: 12 month tiles of the plan.
public struct NativeSubscriptionCalendar: Hashable, Sendable {
    public let tiles: [NativeSubscriptionCalendarTile]
    /// The largest planned charge, the base of the large dot.
    public let largestCharge: Money

    /// The calendar of a complete plan with at least one charge; `nil` otherwise, because a plan with a gap has no
    /// reliable month totals.
    public static func make(plan: NativeSubscriptionPlan) throws -> NativeSubscriptionCalendar? {
        guard plan.isComplete, plan.hasPlottedCharges, let total = plan.total,
            let largest = plan.months.flatMap(\.charges).map(\.amount).max(by: { $0.amount < $1.amount })
        else { return nil }
        let whole = try DecimalQuantization(scale: 0)
        // A month is bold when total / 12 months x 1.15 is below its total: 1200 x month > 115 x plan.
        let twelveMonths = ExactDecimal(integer: 1200)
        let aboveAverage = ExactDecimal(integer: 115)
        let planBase = try total.multiplied(by: aboveAverage).amount
        let largestBase = try largest.multiplied(by: ExactDecimal(integer: 3)).amount
        let tiles = try plan.months.map { month -> NativeSubscriptionCalendarTile in
            let dots = try month.charges.map { charge -> NativeSubscriptionCalendarDot in
                // 5 x charge >= 3 x largest is charge >= 60 percent of the largest. A plan of free charges has no
                // largest charge to compare with, so no dot is large.
                let scaled = try charge.amount.multiplied(by: ExactDecimal(integer: 5)).amount
                return NativeSubscriptionCalendarDot(
                    charge: charge, isLarge: largest.isPositive && scaled >= largestBase)
            }
            return NativeSubscriptionCalendarTile(
                month: month,
                wholeAmount: try MoneyCalculations.quantize(MoneyCalculations.quantity(month.total), using: whole)
                    .money,
                dots: dots, isBold: try month.total.multiplied(by: twelveMonths).amount > planBase)
        }
        return NativeSubscriptionCalendar(tiles: tiles, largestCharge: largest)
    }
}

// MARK: - Charge stream

/// A price change on a stream row: the first day of the new terms, the new price, and the direction of the step.
public struct NativeSubscriptionStreamMark: Hashable, Sendable, Identifiable {
    public enum Direction: Hashable, Sendable { case increase, decrease }

    public let day: FinancialDate
    public let price: Money
    public let direction: Direction

    public var id: FinancialDate { day }
}

/// One subscription of the stream: the span from its first to its last planned charge, a dot for each charge, and the
/// price changes inside the window.
public struct NativeSubscriptionStreamRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let first: FinancialDate
    public let last: FinancialDate
    public let charges: [NativeSubscriptionCharge]
    public let priceChanges: [NativeSubscriptionStreamMark]

    public var id: EntityID<Subscription> { subscriptionID }
}

/// The charge stream on the 12-month axis of the plan: one row for each subscription, largest first.
public struct NativeSubscriptionStream: Hashable, Sendable {
    public let window: FinancialDateRange
    public let rows: [NativeSubscriptionStreamRow]
    /// The first day of every third month from the first month of the window: the labels of the shared axis.
    public let axisMonths: [FinancialDate]

    /// The stream of a complete plan with at least one charge; `nil` otherwise.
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

// MARK: - What if

/// The plan without the subscriptions that the person leaves out. Nothing is written: the result is a pure function
/// of the plan and the set of left-out subscriptions.
public struct NativeSubscriptionWhatIf: Hashable, Sendable {
    /// The 12-month total of the plan.
    public let current: Money
    /// The 12-month total of the plan without the left-out subscriptions.
    public let remaining: Money
    /// What leaving them out saves in 12 months.
    public let saving: Money
    /// The saving divided by 12, exact. The view quantizes it at display only.
    public let savingPerMonth: ExactQuantity
    /// The remaining total over the current total, the width of the what-if bar; `nil` when the plan costs nothing.
    public let remainingShare: ExactRational?
    /// At least one subscription of the plan is left out.
    public let isActive: Bool

    /// The what-if of a complete plan with at least one subscription; `nil` otherwise. An id that is not a row of the
    /// plan is ignored.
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

// MARK: - A month for the rows

extension NativeSubscriptionPlanRow {
    /// The 12-month total divided by 12, exact. The rows show it quantized to the currency scale, half even, when
    /// the person asks for a month (Average a month).
    public var averageMonth: ExactQuantity? {
        try? MoneyCalculations.quotient(total, by: ExactDecimal(integer: 12))
    }
}
