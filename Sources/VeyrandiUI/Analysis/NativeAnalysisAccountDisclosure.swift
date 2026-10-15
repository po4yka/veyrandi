public import VeyrandiCore

/// Display authorization only; this does not grant access to financial sources.
public struct NativeAnalysisAccountDisclosure: Sendable {
    let basis: CalculationReadBasis
    private let available: Set<EntityID<AccountUnit>>
    private let ambiguous: Set<EntityID<AccountUnit>>
    private let hidden: Bool

    public init(read: FinancialEngineRead, hidden: Bool) {
        basis = read.basis
        let active = read.ledger.units.filter { $0.metadata.state.isActive }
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
