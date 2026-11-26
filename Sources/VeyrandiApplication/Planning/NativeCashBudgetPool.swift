public import VeyrandiCore

public struct NativeCashBudgetPool: Hashable, Sendable {
    public struct Account: Hashable, Sendable, Identifiable {
        public let unit: EntityID<AccountUnit>
        public let name: String
        public let balance: Money?
        public var id: EntityID<AccountUnit> { unit }
    }

    public let included: [Account]
    public let excluded: [Account]
    public let deficit: Money
    public let unknownRates: [Currency]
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
