import Foundation
public import VeyrandiCore

public struct NativePlannedItem: Hashable, Sendable, Identifiable {
    public enum Source: Hashable, Sendable {
        case payment(plan: EntityID<RepeatingPayment>, slot: FinancialDate)
        case subscription(EntityID<Subscription>)
    }

    public let source: Source
    public let name: String
    public let date: FinancialDate
    public let amount: Money?
    public let isEstimate: Bool
    public let status: NativeOccurrenceStatus?
    public let category: String?
    public let identity: NativeEntityIdentity
    public let isIncome: Bool

    public init(
        source: Source, name: String, date: FinancialDate, amount: Money?, isEstimate: Bool,
        status: NativeOccurrenceStatus?, category: String? = nil, identity: NativeEntityIdentity? = nil,
        isIncome: Bool = false
    ) {
        self.source = source
        self.name = name
        self.date = date
        self.amount = amount
        self.isEstimate = isEstimate
        self.status = status
        self.category = category
        self.isIncome = isIncome
        if let identity {
            self.identity = identity
        } else if case .subscription = source {
            self.identity = .subscription(nil)
        } else {
            self.identity = .uncategorized
        }
    }

    public func isHandled(asOf today: FinancialDate) -> Bool { status == nil && date < today }

    public var id: String {
        switch source {
        case .payment(let plan, let slot): "payment/\(plan.rawValue.uuidString)/\(NativeSubscriptionPlan.dayKey(slot))"
        case .subscription(let id): "subscription/\(id.rawValue.uuidString)/\(NativeSubscriptionPlan.dayKey(date))"
        }
    }
}

public struct NativePlannedDay: Hashable, Sendable, Identifiable {
    public let date: FinancialDate
    public let items: [NativePlannedItem]
    public let totals: [Money]
    public let income: [Money]
    public let hasGap: Bool

    public var id: FinancialDate { date }

    public init(date: FinancialDate, items: [NativePlannedItem]) throws {
        self.date = date
        self.items = items
        totals = try Self.sums(items.filter { !$0.isIncome })
        income = try Self.sums(items.filter(\.isIncome))
        hasGap = items.contains { $0.amount == nil }
    }

    private static func sums(_ items: [NativePlannedItem]) throws -> [Money] {
        var totals: [Money] = []
        for amount in items.compactMap(\.amount) {
            if let index = totals.firstIndex(where: { $0.currency == amount.currency }) {
                totals[index] = try totals[index].adding(amount)
            } else {
                totals.append(amount)
            }
        }
        return totals
    }
}

public struct NativePlannedMonth: Hashable, Sendable {
    public let month: NativeStoryMonth
    public let leadingBlanks: Int
    public let days: [NativePlannedDay]
}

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

public struct NativePlannedAgenda: Hashable, Sendable {
    public let window: FinancialDateRange
    public let groups: [NativePlannedDay]
}

public enum NativePlannedCalendar {
    public static let agendaDays = 14

    public static func items(
        in book: LedgerBook, window: FinancialDateRange, asOf: FinancialDate
    ) throws -> [NativePlannedItem] {
        let payments = try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: asOf)
            .filter(\.isOpen)
            .map { occurrence in
                let category = book.catalog.categories.first { $0.id == occurrence.category?.id }
                return NativePlannedItem(
                    source: .payment(plan: occurrence.plan, slot: occurrence.slot), name: occurrence.name,
                    date: occurrence.dueDate, amount: occurrence.remaining, isEstimate: occurrence.isEstimate,
                    status: occurrence.status, category: category?.name,
                    identity: category.map(NativeEntityIdentity.of), isIncome: occurrence.isIncome)
            }
        let charges = try subscriptionItems(plans: book.planning.subscriptions, window: window, book: book)
        return (payments + charges).sorted {
            $0.date == $1.date ? ($0.name == $1.name ? $0.id < $1.id : $0.name < $1.name) : $0.date < $1.date
        }
    }

    static func subscriptionItems(
        plans: [SubscriptionPlan], window: FinancialDateRange, book: LedgerBook? = nil
    ) throws -> [NativePlannedItem] {
        try plans.filter { $0.subscription.metadata.state.isActive }.flatMap { plan in
            let expansion = try NativeSubscriptionExpansion(plan: plan, window: window)
            let source = NativePlannedItem.Source.subscription(plan.subscription.id)
            let category = book.flatMap { NativeEntityIdentity.subscriptionCategory(plan.subscription, in: $0) }
            let identity =
                book.map { NativeEntityIdentity.subscription(plan.subscription, in: $0) } ?? .subscription(nil)
            return expansion.charges.map {
                NativePlannedItem(
                    source: source, name: $0.name, date: $0.date, amount: $0.amount, isEstimate: $0.isEstimate,
                    status: nil,
                    category: category?.name, identity: identity)
            }
                + expansion.gaps.map {
                    NativePlannedItem(
                        source: source, name: $0.name, date: $0.date, amount: nil, isEstimate: false, status: nil,
                        category: category?.name, identity: identity)
                }
        }
    }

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

public struct NativeSubscriptionMonthCostRow: Hashable, Sendable, Identifiable {
    public let subscriptionID: EntityID<Subscription>
    public let name: String
    public let date: FinancialDate
    public let amount: Money
    public let charges: [NativeSubscriptionCharge]
    public let percent: Int?

    public var id: EntityID<Subscription> { subscriptionID }
    public var chargeCount: Int { charges.count }
}

public struct NativeSubscriptionMonthCost: Hashable, Sendable {
    public let month: NativeStoryMonth
    public let total: Money?
    public let rows: [NativeSubscriptionMonthCostRow]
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
        let percents = try PercentageAllocation.allocate(ranked.map { ExactRational($0.amount.amount) }, scale: 0)
        let rows = ranked.indices.map { index in
            ranked[index].with(percent: percents.flatMap { Int($0[index].canonicalString) })
        }
        let total = try rows.dropFirst().reduce(rows.first?.amount) { sum, row in try sum?.adding(row.amount) }
        return .init(
            month: month, total: total, rows: rows,
            otherCurrency: try other.filter { !$0.charges.isEmpty }.compactMap(row).sorted { $0.name < $1.name },
            gaps: plotted.flatMap(\.gaps).sorted { $0.date < $1.date })
    }

    private static func row(_ expansion: NativeSubscriptionExpansion) throws -> NativeSubscriptionMonthCostRow? {
        guard expansion.currencies.count == 1, let currency = expansion.currencies.first,
            let first = expansion.charges.first
        else { return nil }
        return .init(
            subscriptionID: expansion.subscriptionID, name: expansion.name, date: first.date,
            amount: try expansion.total(in: currency), charges: expansion.charges, percent: nil)
    }
}

extension NativeSubscriptionMonthCostRow {
    fileprivate func with(percent: Int?) -> NativeSubscriptionMonthCostRow {
        .init(
            subscriptionID: subscriptionID, name: name, date: date, amount: amount, charges: charges, percent: percent)
    }
}
