/// `CoverageSides` decides which obligation direction a covering component can back. A balanced debt or transfer
/// principal component moves value between two sides, and its movements on credit accounts are the counter side.
/// The rule ignores those movements. Every other component keeps all its movements. Planning validation and the
/// forecast run use this one rule.
struct CoverageSides {
    private let creditUnits: Set<ScopedReference<AccountUnit>>
    private let purposes: [ScopedReference<EventComponent>: ComponentPurpose]

    init(spaceID: SpaceID, accounts: [Account], units: [AccountUnit], events: [LedgerEvent]) {
        let creditAccounts = Set(accounts.filter { $0.type == .credit }.map(\.id))
        creditUnits = Set(
            units.filter { creditAccounts.contains($0.account.id) }.map { ScopedReference(spaceID: spaceID, id: $0.id) }
        )
        purposes = Dictionary(
            events.flatMap(\.components).map { (ScopedReference(spaceID: spaceID, id: $0.id), $0.purpose) },
            uniquingKeysWith: { first, _ in first })
    }

    /// The direction of the payer-side movements, or nil when they are empty or do not all have one nonzero sign.
    func direction(
        of movements: [AccountMovement], component: ScopedReference<EventComponent>
    ) throws -> ObligationDirection? {
        let linked = try payerSide(of: movements, component: component)
        guard !linked.isEmpty else { return nil }
        if linked.allSatisfy(\.amount.isNegative) { return .payable }
        if linked.allSatisfy(\.amount.isPositive) { return .receivable }
        return nil
    }

    private func payerSide(
        of movements: [AccountMovement], component: ScopedReference<EventComponent>
    ) throws -> [AccountMovement] {
        guard let purpose = purposes[component], [.debtPrincipal, .transferPrincipal].contains(purpose),
            try isBalanced(movements)
        else { return movements }
        return movements.filter { !creditUnits.contains($0.accountUnit) }
    }

    private func isBalanced(_ movements: [AccountMovement]) throws -> Bool {
        for group in Dictionary(grouping: movements, by: { $0.amount.currency }).values {
            guard try PlanningValidation.total(group.map(\.amount), currency: group[0].amount.currency).isZero else {
                return false
            }
        }
        return !movements.isEmpty
    }
}
