public import Foundation
public import VeyrandiCore

public struct NativePromise: Hashable, Sendable, Identifiable {
    public enum Source: Hashable, Sendable {
        case payment(EntityID<RepeatingPayment>)
        case subscription(EntityID<Subscription>)

        public var uuid: UUID {
            switch self {
            case .payment(let id): id.rawValue
            case .subscription(let id): id.rawValue
            }
        }
    }

    public enum End: Hashable, Sendable {
        case last(FinancialDate)
        case planned(FinancialDate)
    }

    public let id: Source
    public let name: String
    public let dates: [FinancialDate]
    public let end: End?
    public let isEstimate: Bool
    public let months: [ExactRational]?

    public var hours: ExactRational? { NativePromisedTime.sum(months ?? [nil]) }
    public var onlyDate: FinancialDate? { dates.count == 1 ? dates.first : nil }
    public var isLast: Bool { if case .last = end { true } else { false } }
}

public struct NativePromisedTime: Hashable, Sendable {
    public let months: [FinancialDate]
    public let promises: [NativePromise]

    public func hours(without released: Set<NativePromise.ID> = []) -> ExactRational? {
        Self.sum(kept(released).map(\.hours))
    }

    public var pricedHours: ExactRational? { Self.sum(promises.filter { $0.months != nil }.map(\.hours)) }

    public func load(without released: Set<NativePromise.ID> = []) -> [ExactRational]? {
        let kept = kept(released).map(\.months)
        var load: [ExactRational] = []
        for index in months.indices {
            guard let hours = Self.sum(kept.map { $0?[index] }) else { return nil }
            load.append(hours)
        }
        return load
    }

    public func kept(_ released: Set<NativePromise.ID>) -> [NativePromise] {
        promises.filter { !released.contains($0.id) }
    }

    static func sum(_ parts: [ExactRational?]) -> ExactRational? {
        parts.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, $1) }
    }

    public static func hasSource(in book: LedgerBook) -> Bool {
        book.planning.repeatingPayments.contains {
            $0.payment.metadata.state.isActive && $0.payment.direction == .payable
        } || book.planning.subscriptions.contains { $0.subscription.metadata.state.isActive }
    }

    public static func make(
        in book: LedgerBook, today: FinancialDate, lifeTime: NativeLifeTime
    ) throws -> NativePromisedTime {
        let window = try NativeSubscriptionPlan.window(after: today)
        let months = try (0..<12).map { try NativeSubscriptionPlan.firstDay(ofMonthAt: $0, from: window.start) }
        let costs = try NativePlannedCalendar.items(in: book, window: window, asOf: today).filter {
            !$0.isIncome && $0.amount?.isZero != true
        }
        let ends = try ends(in: book, window: window)
        let currency = lifeTime.rate(on: today)?.currency
        let promises = Dictionary(grouping: costs) { NativePromise.Source($0.source) }.compactMap { id, items in
            items.first.map { first in
                NativePromise(
                    id: id, name: first.name, dates: items.map(\.date), end: end(ends[id], after: items),
                    isEstimate: items.contains { $0.isEstimate || $0.amount?.currency != currency },
                    months: hours(items, months: months, today: today, lifeTime: lifeTime))
            }
        }
        return .init(months: months, promises: try promises.sorted(by: precedes))
    }

    private static func hours(
        _ items: [NativePlannedItem], months: [FinancialDate], today: FinancialDate, lifeTime: NativeLifeTime
    ) -> [ExactRational]? {
        var hours = [ExactRational](repeating: .zero, count: months.count)
        for item in items {
            guard let amount = item.amount, let month = months.lastIndex(where: { $0 <= item.date }),
                let time = lifeTime.hours(ExactRational(amount.amount), in: amount.currency, on: today),
                let sum = NativeLifeTime.sum(hours[month], time)
            else { return nil }
            hours[month] = sum
        }
        return hours
    }

    private static func ends(
        in book: LedgerBook, window: FinancialDateRange
    ) throws -> [NativePromise.Source: NativePromise.End] {
        var ends: [NativePromise.Source: NativePromise.End] = [:]
        for plan in book.planning.repeatingPayments {
            guard let last = plan.payment.lastDay, last <= window.end else { continue }
            ends[.payment(plan.payment.id)] = .last(last)
        }
        for plan in book.planning.subscriptions where plan.subscription.metadata.state.isActive {
            let expansion = try NativeSubscriptionExpansion(plan: plan, window: window)
            guard expansion.end <= window.end else { continue }
            ends[.subscription(plan.subscription.id)] =
                expansion.cancelled ? .last(expansion.end) : .planned(expansion.end)
        }
        return ends
    }

    private static func end(_ end: NativePromise.End?, after items: [NativePlannedItem]) -> NativePromise.End? {
        guard case .last(let day)? = end, let paid = items.map(\.date).max() else { return end }
        return .last(max(day, paid))
    }

    private static func precedes(_ left: NativePromise, _ right: NativePromise) throws -> Bool {
        switch (left.hours, right.hours) {
        case (nil, .some): return false
        case (.some, nil): return true
        case let (one?, two?) where one != two: return try one.compared(to: two) == .orderedDescending
        default:
            let order = left.name.localizedStandardCompare(right.name)
            return order == .orderedSame
                ? left.id.uuid.uuidString < right.id.uuid.uuidString : order == .orderedAscending
        }
    }
}

extension NativePromise.Source {
    init(_ source: NativePlannedItem.Source) {
        switch source {
        case .payment(let plan, _): self = .payment(plan)
        case .subscription(let id): self = .subscription(id)
        }
    }
}
