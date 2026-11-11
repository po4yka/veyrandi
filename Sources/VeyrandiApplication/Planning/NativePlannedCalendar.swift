import Foundation
public import VeyrandiCore

/// One thing that is planned on a day: a payment of a repeating rule or a charge of a subscription.
public struct NativePlannedItem: Hashable, Sendable, Identifiable {
    /// Where a row opens: the occurrence sheet, or the page of the subscription.
    public enum Source: Hashable, Sendable {
        case payment(plan: EntityID<RepeatingPayment>, slot: FinancialDate)
        case subscription(EntityID<Subscription>)
    }

    public let source: Source
    public let name: String
    public let date: FinancialDate
    /// What is still to pay. `nil` when the schedule has no price for this date: a gap, never a zero.
    public let amount: Money?
    public let isEstimate: Bool
    /// The state of a payment. A subscription charge has none: a schedule does not confirm payment.
    public let status: NativeOccurrenceStatus?
    public let category: String?
    public let identity: NativeEntityIdentity

    public init(
        source: Source, name: String, date: FinancialDate, amount: Money?, isEstimate: Bool,
        status: NativeOccurrenceStatus?, category: String? = nil, identity: NativeEntityIdentity? = nil
    ) {
        self.source = source
        self.name = name
        self.date = date
        self.amount = amount
        self.isEstimate = isEstimate
        self.status = status
        self.category = category
        if let identity {
            self.identity = identity
        } else if case .subscription = source {
            self.identity = .subscription(nil)
        } else {
            self.identity = .uncategorized
        }
    }

    /// A subscription charge before today. An open payment before today is overdue, not handled.
    public func isHandled(asOf today: FinancialDate) -> Bool { status == nil && date < today }

    public var id: String {
        switch source {
        case .payment(let plan, let slot): "payment/\(plan.rawValue.uuidString)/\(NativeSubscriptionPlan.dayKey(slot))"
        case .subscription(let id): "subscription/\(id.rawValue.uuidString)/\(NativeSubscriptionPlan.dayKey(date))"
        }
    }
}

/// The items of one day with the exact sum of each currency. Currencies are never added together.
public struct NativePlannedDay: Hashable, Sendable, Identifiable {
    public let date: FinancialDate
    public let items: [NativePlannedItem]
    public let totals: [Money]
    /// An item of the day has no price, so the totals are only a known subtotal.
    public let hasGap: Bool

    public var id: FinancialDate { date }

    public init(date: FinancialDate, items: [NativePlannedItem]) throws {
        self.date = date
        self.items = items
        var totals: [Money] = []
        for amount in items.compactMap(\.amount) {
            if let index = totals.firstIndex(where: { $0.currency == amount.currency }) {
                totals[index] = try totals[index].adding(amount)
            } else {
                totals.append(amount)
            }
        }
        self.totals = totals
        hasGap = items.contains { $0.amount == nil }
    }
}

/// A month grid of planned items. `days` holds every day of the month in date order.
public struct NativePlannedMonth: Hashable, Sendable {
    public let month: NativeStoryMonth
    /// Empty cells before the first day. `firstWeekday` moves only this; no date changes.
    public let leadingBlanks: Int
    public let days: [NativePlannedDay]
}

/// Seven days from the first day of a week. `firstWeekday` counts as `Calendar` does (1 for Sunday).
public struct NativeCalendarWeek: Hashable, Sendable {
    public let days: [FinancialDate]
    private let firstWeekday: Int

    public init(containing day: FinancialDate, firstWeekday: Int) throws {
        let offset = (NativeStoryMonth.weekday(of: day) - firstWeekday + 7) % 7
        let start = try day.adding(days: -offset)
        days = try (0..<7).map { try start.adding(days: $0) }
        self.firstWeekday = firstWeekday
    }

    public func moved(by weeks: Int) throws -> NativeCalendarWeek {
        try .init(containing: days[0].adding(days: 7 * weeks), firstWeekday: firstWeekday)
    }
}

/// The 14 days of the Upcoming block of Planning.
public struct NativePlannedAgenda: Hashable, Sendable {
    public let window: FinancialDateRange
    /// Only the days that hold an item, in date order.
    public let groups: [NativePlannedDay]
}

/// The one read of what is planned: open payments of persisted rules and charges of active subscriptions. The calendar
/// Planned view and the Planning agenda read from here. Nothing here writes or converts.
public enum NativePlannedCalendar {
    public static let agendaDays = 14

    /// The items of the window by date, then name. A payment that needs no record is no longer planned.
    public static func items(
        in book: LedgerBook, window: FinancialDateRange, asOf: FinancialDate
    ) throws -> [NativePlannedItem] {
        let payments = try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: asOf)
            .filter(\.isOpen)
            .map { occurrence in
                NativePlannedItem(
                    source: .payment(plan: occurrence.plan, slot: occurrence.slot), name: occurrence.name,
                    date: occurrence.dueDate, amount: occurrence.remaining, isEstimate: occurrence.isEstimate,
                    status: occurrence.status, category: category(of: occurrence.plan, in: book)?.name,
                    identity: category(of: occurrence.plan, in: book).map(NativeEntityIdentity.of))
            }
        let charges = try subscriptionItems(plans: book.planning.subscriptions, window: window, book: book)
        return (payments + charges).sorted {
            $0.date == $1.date ? ($0.name == $1.name ? $0.id < $1.id : $0.name < $1.name) : $0.date < $1.date
        }
    }

    private static func category(of id: EntityID<RepeatingPayment>, in book: LedgerBook) -> VeyrandiCore.Category? {
        guard let plan = book.planning.repeatingPayments.first(where: { $0.payment.id == id }),
            let category = plan.currentTerms?.category?.id
        else { return nil }
        return book.catalog.categories.first { $0.id == category }
    }

    /// A date with no price stays a row with no amount, so an incomplete schedule does not disappear.
    static func subscriptionItems(
        plans: [SubscriptionPlan], window: FinancialDateRange, book: LedgerBook? = nil
    ) throws -> [NativePlannedItem] {
        try plans.filter { $0.subscription.metadata.state.isActive }.flatMap { plan in
            let expansion = try NativeSubscriptionExpansion(plan: plan, window: window)
            let source = NativePlannedItem.Source.subscription(plan.subscription.id)
            let category = book.flatMap { NativeEntityIdentity.subscriptionCategory(plan.subscription, in: $0) }
            let identity = NativeEntityIdentity.subscription(category?.color)
            return expansion.charges.map {
                NativePlannedItem(
                    source: source, name: $0.name, date: $0.date, amount: $0.amount, isEstimate: false, status: nil,
                    category: category?.name, identity: identity)
            }
                + expansion.gaps.map {
                    NativePlannedItem(
                        source: source, name: $0.name, date: $0.date, amount: nil, isEstimate: false, status: nil,
                        category: category?.name, identity: identity)
                }
        }
    }

    /// Only the days that hold an item, in date order.
    public static func groups(_ items: [NativePlannedItem]) throws -> [NativePlannedDay] {
        try Dictionary(grouping: items, by: \.date).sorted { $0.key < $1.key }.map {
            try NativePlannedDay(date: $0.key, items: $0.value)
        }
    }

    public static func month(
        _ month: NativeStoryMonth, items: [NativePlannedItem], firstWeekday: Int
    ) throws -> NativePlannedMonth {
        let start = try month.first
        let byDate = Dictionary(grouping: items, by: \.date)
        let days = try (0...start.days(to: try month.last)).map { offset -> NativePlannedDay in
            let date = try start.adding(days: offset)
            return try NativePlannedDay(date: date, items: byDate[date] ?? [])
        }
        return .init(
            month: month, leadingBlanks: (NativeStoryMonth.weekday(of: start) - firstWeekday + 7) % 7, days: days)
    }

    /// Each of the 14 days from `today` with its items, for the Overview Upcoming runway. A day without an item stays,
    /// so the runway keeps its columns.
    public static func runway(_ items: [NativePlannedItem], from today: FinancialDate) throws -> [NativePlannedDay] {
        try (0..<agendaDays).map { offset in
            let date = try today.adding(days: offset)
            return try NativePlannedDay(date: date, items: items.filter { $0.date == date })
        }
    }

    public static func runway(in book: LedgerBook, today: FinancialDate) throws -> [NativePlannedDay] {
        let window = try FinancialDateRange(start: today, end: today.adding(days: agendaDays - 1))
        return try runway(try items(in: book, window: window, asOf: today), from: today)
    }

    public static func agenda(in book: LedgerBook, today: FinancialDate) throws -> NativePlannedAgenda {
        let window = try FinancialDateRange(start: today, end: today.adding(days: agendaDays - 1))
        return .init(window: window, groups: try groups(try items(in: book, window: window, asOf: today)))
    }
}

/// One subscription in the month cost card.
public struct NativeSubscriptionMonthCostRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    /// The first charge of the month.
    public let date: FinancialDate
    public let amount: Money
    public let chargeCount: Int
    /// The whole percent that adds up to 100 with the other ranked rows. `nil` in another currency.
    public let percent: Int?

    public var id: EntityID<Subscription> { subscriptionID }
}

/// The subscriptions of one month for the cost card: the total, the ranked rows, and what stays out of the total.
public struct NativeSubscriptionMonthCost: Hashable, Sendable {
    public let month: NativeStoryMonth
    /// `nil` when nothing is planned in the plot currency.
    public let total: Money?
    /// Largest first; a tie goes to the earlier charge, then the name.
    public let rows: [NativeSubscriptionMonthCostRow]
    /// Not converted, and not in the total.
    public let otherCurrency: [NativeSubscriptionMonthCostRow]
    public let gaps: [NativeSubscriptionPlanGap]

    public var isComplete: Bool { gaps.isEmpty }

    public static func make(
        plans: [SubscriptionPlan], month: NativeStoryMonth, reportingCurrency: Currency?
    ) throws -> NativeSubscriptionMonthCost {
        let active = plans.filter { $0.subscription.metadata.state.isActive }
        let currency = reportingCurrency ?? active.first?.reportingCurrency
        let window = try FinancialDateRange(start: try month.first, end: try month.last)
        let expansions = try active.map { try NativeSubscriptionExpansion(plan: $0, window: window) }
        let plotted = expansions.filter { $0.currencies.allSatisfy { $0 == currency } }
        let other = expansions.filter { !$0.currencies.allSatisfy { $0 == currency } }

        let ranked = try plotted.filter { !$0.charges.isEmpty }.compactMap(row).sorted { lhs, rhs in
            if lhs.amount.amount != rhs.amount.amount { return lhs.amount.amount > rhs.amount.amount }
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
        let percents = try NativeOverviewShares.allocate(ranked.map { ExactRational($0.amount.amount) }, scale: 0)
        let rows = ranked.indices.map { index in
            ranked[index].with(percent: percents.flatMap { Int($0[index].canonicalString) })
        }
        let total = try rows.dropFirst().reduce(rows.first?.amount) { sum, row in try sum?.adding(row.amount) }
        return .init(
            month: month, total: total, rows: rows,
            otherCurrency: try other.filter { !$0.charges.isEmpty }.compactMap(row).sorted { $0.name < $1.name },
            gaps: plotted.flatMap(\.gaps).sorted { $0.date < $1.date })
    }

    /// A row in one currency. A subscription whose terms mix currencies in the month has no one amount and no row.
    private static func row(_ expansion: NativeSubscriptionExpansion) throws -> NativeSubscriptionMonthCostRow? {
        guard expansion.currencies.count == 1, let currency = expansion.currencies.first,
            let first = expansion.charges.first
        else { return nil }
        return .init(
            subscriptionID: expansion.subscriptionID, name: expansion.name, date: first.date,
            amount: try expansion.total(in: currency), chargeCount: expansion.charges.count, percent: nil)
    }
}

extension NativeSubscriptionMonthCostRow {
    fileprivate func with(percent: Int?) -> NativeSubscriptionMonthCostRow {
        .init(
            subscriptionID: subscriptionID, name: name, date: date, amount: amount, chargeCount: chargeCount,
            percent: percent)
    }
}
