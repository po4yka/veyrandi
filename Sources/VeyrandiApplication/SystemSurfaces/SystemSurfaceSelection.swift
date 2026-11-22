public import Foundation
import VeyrandiCore

/// What one widget is configured to show. Nil and empty values keep the defaults: the current space, the current
/// period, the main budget, every account, and the current trip.
public struct SystemSurfaceSelection: Hashable, Sendable {
    public enum Period: Hashable, Sendable { case current, previous }

    public var spaceID: UUID?
    public var period: Period
    public var budgetID: UUID?
    public var accountIDs: Set<UUID>
    public var tripID: UUID?

    public init(
        spaceID: UUID? = nil, period: Period = .current, budgetID: UUID? = nil, accountIDs: Set<UUID> = [],
        tripID: UUID? = nil
    ) {
        self.spaceID = spaceID; self.period = period; self.budgetID = budgetID
        self.accountIDs = accountIDs; self.tripID = tripID
    }

    /// An explicit selection must be present in full before the widget can show its figures.
    public func content(in snapshot: SystemSurfaceSnapshot) -> SystemSurfaceContent? {
        guard case .ready(let current) = snapshot.state else { return nil }
        let space: SystemSurfaceContent
        if let spaceID, spaceID != current.spaceID {
            guard let selected = snapshot.otherSpaces.first(where: { $0.spaceID == spaceID }) else { return nil }
            space = selected
        } else {
            space = current
        }
        guard budgetID.map({ id in space.budgets.contains { $0.budgetID == id } }) ?? true,
            tripID.map({ id in space.trips.contains { $0.tripID == id } }) ?? true,
            accountIDs.isSubset(of: Set((space.accounts?.rows ?? []).map(\.unitID)))
        else { return nil }
        return .init(
            spaceID: space.spaceID, spaceName: space.spaceName, reportingCurrency: space.reportingCurrency,
            cashFlow: period == .current ? space.cashFlow : space.previousCashFlow,
            previousCashFlow: space.previousCashFlow, budgets: Self.first(space.budgets, \.budgetID, budgetID),
            accounts: space.accounts?.selecting(accountIDs, reportingCurrency: space.reportingCurrency),
            upcoming: space.upcoming, netWorth: space.netWorth, trips: Self.first(space.trips, \.tripID, tripID),
            subscriptions: space.subscriptions)
    }

    private static func first<Item>(_ items: [Item], _ id: KeyPath<Item, UUID>, _ selected: UUID?) -> [Item] {
        items.filter { $0[keyPath: id] == selected } + items.filter { $0[keyPath: id] != selected }
    }
}

extension SystemSurfaceAccounts {
    /// The rows of an accepted set with their own total. An empty set keeps every row.
    fileprivate func selecting(_ ids: Set<UUID>, reportingCurrency: String) -> SystemSurfaceAccounts {
        let selected = rows.filter { ids.contains($0.unitID) }
        guard !selected.isEmpty, selected.count != rows.count else { return self }
        var total: SystemSurfaceAmount?
        let values = selected.compactMap(\.converted)
        if values.count == selected.count, let first = values.first {
            let sum = values.dropFirst().reduce(Optional(first.money)) { partial, value in
                partial.flatMap { try? $0.adding(value.money) }
            }
            total = sum.map { .init($0, isEstimated: values.contains(where: \.isEstimated)) }
        }
        return .init(
            total: total, missingRates: selected.filter(\.isMissingRate).count,
            ratesDate: selected.contains { $0.currency != reportingCurrency } ? ratesDate : nil, rows: selected)
    }
}
