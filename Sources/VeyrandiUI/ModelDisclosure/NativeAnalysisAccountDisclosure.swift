public import VeyrandiCore

public struct NativeAnalysisAccountDisclosure: Sendable {
    let basis: CalculationReadBasis
    private let available: Set<EntityID<AccountUnit>>
    private let ambiguous: Set<EntityID<AccountUnit>>
    private let hidden: Bool

    static func eligibleUnits(in read: FinancialEngineRead, includingArchived: Bool) -> [AccountUnit] {
        func usable(_ state: LifecycleState) -> Bool {
            includingArchived ? state.hasFinancialEffect : state.isActive
        }
        let accounts = Set(read.ledger.accounts.filter { usable($0.metadata.state) }.map(\.id))
        return read.ledger.units.filter { usable($0.metadata.state) && accounts.contains($0.account.id) }
    }

    public init(read: FinancialEngineRead, hidden: Bool, includingArchived: Bool = false) {
        basis = read.basis
        let active = Self.eligibleUnits(in: read, includingArchived: includingArchived)
        available = Set(active.map(\.id))
        let groups = Dictionary(grouping: active, by: \.currency)
        ambiguous = Set(groups.values.filter { $0.count > 1 }.flatMap { $0.map(\.id) })
        self.hidden = hidden
    }

    public func requiresReveal(_ units: Set<EntityID<AccountUnit>>) -> Bool {
        hidden && !units.isDisjoint(with: ambiguous)
    }

    func permits(_ units: Set<EntityID<AccountUnit>>) -> Bool {
        units.isSubset(of: available) && !requiresReveal(units)
    }
}
