public import VeyrandiCore

/// Where the unassigned pool of the cash budgets comes from: the included and excluded accounts, the deficit, the
/// currencies without a rate, and what budgets, goals and plans already hold. Expected income and credit are never
/// counted.
public struct NativeCashBudgetPool: Hashable, Sendable {
    public struct Account: Hashable, Sendable, Identifiable {
        public let unit: EntityID<AccountUnit>
        public let name: String
        /// The anchored balance of an included account; nil for an excluded account.
        public let balance: Money?
        public var id: EntityID<AccountUnit> { unit }
    }

    public let included: [Account]
    public let excluded: [Account]
    /// The net of the included balances when it is below zero; zero otherwise.
    public let deficit: Money
    /// The currencies with no rate to the pool currency. Their money is left out of the pool.
    public let unknownRates: [Currency]
    /// What budgets, goals and plans hold, in the pool currency. Nil when a hold of another currency is included.
    public let heldByBudgets: Money?
    public let heldByGoals: Money?
    public let heldByPlans: Money?
    public let unassigned: Money

    public static func make(run: FundingRun, book: LedgerBook) throws -> Self {
        let currency = run.read.reportingCurrency
        let units = Dictionary(uniqueKeysWithValues: book.units.map { ($0.id, $0) })
        let accounts = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0) })
        func name(_ unit: EntityID<AccountUnit>) -> String {
            units[unit].flatMap { accounts[$0.account.id]?.name } ?? ""
        }
        let included = run.backing.map { Account(unit: $0.unit.id, name: name($0.unit.id), balance: $0.balance) }
        let excluded = run.excludedUnits.filter { units[$0.id]?.metadata.state.isActive == true }
            .map { Account(unit: $0.id, name: name($0.id), balance: nil) }
        let unknown = Set(
            run.gaps.compactMap { gap -> Currency? in
                if case .conversion(let pair) = gap { return pair.source }
                return nil
            })
        let budgets = Set(book.planning.budgets.compactMap { $0.fundingTarget?.id })
        let goals = Set(book.planning.goals.map(\.target.id))
        // Index 0 holds budgets, 1 goals and 2 plans. A hold in another currency makes its total unknown.
        var held = Array(repeating: Money(.zero, currency: currency), count: 3)
        var partial: Set<Int> = []
        for allocation in run.read.records.allocations where allocation.metadata.state.hasFinancialEffect {
            guard let remaining = run.outstanding[allocation.id], !remaining.isZero else { continue }
            let group = budgets.contains(allocation.target.id) ? 0 : goals.contains(allocation.target.id) ? 1 : 2
            guard remaining.currency == currency else {
                partial.insert(group)
                continue
            }
            held[group] = try held[group].adding(remaining)
        }
        func total(_ group: Int) -> Money? { partial.contains(group) ? nil : held[group] }
        return .init(
            included: included, excluded: excluded, deficit: run.deficit,
            unknownRates: unknown.sorted { $0.code < $1.code }, heldByBudgets: total(0),
            heldByGoals: total(1), heldByPlans: total(2), unassigned: run.unassigned)
    }
}
