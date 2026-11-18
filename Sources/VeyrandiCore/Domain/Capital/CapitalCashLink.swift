/// Checks that a cash event a holding or cost history points at is the cash of the movement or trade it names.
enum CapitalCashLink {
    /// Each effective acquisition or disposal that states a cash event needs that event in the input, dated like the
    /// movement, with principal cash moving out for an acquisition and in for a disposal. A transfer has no cash.
    static func validate(_ input: AssetPositionInput) throws {
        for movement in input.movements where movement.metadata.state.hasFinancialEffect {
            guard let reference = movement.definition.cashEvent else { continue }
            let kind = movement.definition.kind
            guard kind == .acquisition || kind == .disposal else {
                throw DomainValidationError.invalidValue("transfer cash event")
            }
            guard let event = input.events.first(where: { $0.id == reference.id }),
                event.metadata.state.hasFinancialEffect, event.dates.financialDate == movement.definition.date
            else {
                throw DomainValidationError.missingReference("movement cash event")
            }
            let principal = Set(event.components.filter { $0.purpose == .assetPrincipal }.map(\.id))
            let principalMovements = event.movements.filter { principal.contains($0.component.id) }
            guard !principalMovements.isEmpty,
                principalMovements.allSatisfy({ $0.amount.isNegative == kind.isIncrease })
            else {
                throw DomainValidationError.invalidValue("movement cash direction")
            }
            let cash = Set(event.components.filter { [.assetPrincipal, .fee].contains($0.purpose) }.map(\.id))
            try requireAccount(
                event.movements.filter { cash.contains($0.component.id) }, account: input.position.account,
                units: input.accountUnits)
        }
    }

    /// When a position states an account, every checked cash movement belongs to it through a supplied account unit.
    static func requireAccount(
        _ movements: [AccountMovement], account: ScopedReference<Account>?, units: [AccountUnit]
    ) throws {
        guard let account else { return }
        for movement in movements {
            guard let unit = units.first(where: { $0.id == movement.accountUnit.id }) else {
                throw DomainValidationError.missingReference("cash account unit")
            }
            guard unit.account == account else { throw DomainValidationError.invalidValue("cash account") }
        }
    }
}

public enum CapitalReconciliation {
    /// A holding and a cost history of one position at one date must report the same quantity.
    public static func requireMatching(holding: AssetHolding, history: CostBasisHistory) throws {
        guard holding.position == history.inventory.position, holding.asOf == history.asOf else {
            throw DomainValidationError.conflict
        }
        try requireMatching(quantity: holding.quantity, inventory: history.inventory)
    }
    /// A known holding basis must equal the cost of the lots that the history still holds. An unknown basis or a
    /// lot of unknown cost is a gap of its own, so it is not compared.
    static func requireMatching(basis: ExactQuantity?, inventory: CostBasisInventory) throws {
        guard let basis else { return }
        var total = ExactRational.zero
        for lot in inventory.lots where lot.quantity.isPositive {
            guard let cost = lot.cost else { return }
            total = try total.adding(cost.value)
        }
        guard basis.value == total else {
            throw DomainValidationError.invalidValue("holding basis disagrees with cost history")
        }
    }
    static func requireMatching(quantity: ExactDecimal, inventory: CostBasisInventory) throws {
        let total = try inventory.lots.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
        guard quantity == total else { throw DomainValidationError.conflict }
    }
}
