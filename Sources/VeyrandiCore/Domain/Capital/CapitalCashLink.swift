enum CapitalCashLink {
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
    public static func requireMatching(holding: AssetHolding, history: CostBasisHistory) throws {
        guard holding.position == history.inventory.position, holding.asOf == history.asOf else {
            throw DomainValidationError.conflict
        }
        try requireMatching(quantity: holding.quantity, inventory: history.inventory)
    }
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
