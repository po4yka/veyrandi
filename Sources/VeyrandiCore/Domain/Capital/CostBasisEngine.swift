public enum CostBasisEngine {
    public static func inventory(
        position: ScopedReference<AssetPosition>, currency: Currency,
        lots: [CostLot], disposals: [LotDisposal] = []
    ) throws -> CostBasisInventory {
        try CapitalArithmetic.scoped(lots, space: position.spaceID)
        try CapitalArithmetic.scoped(disposals, space: position.spaceID)
        for disposal in disposals {
            guard lots.contains(where: { $0.id == disposal.lot.id }) else {
                throw DomainValidationError.missingReference("disposed inventory lot")
            }
        }
        let retained = try lots.filter { $0.metadata.state.hasFinancialEffect }.map { lot in
            guard lot.position == position else { throw DomainValidationError.missingReference("inventory position") }
            let quantity = try lot.remainingQuantity(after: disposals.filter { $0.lot.id == lot.id })
            let ratio = try ExactRational(quantity).divided(by: ExactRational(lot.basis.quantity))
            let cost = try lot.basis.cost.map { money in
                try money.require(currency: currency)
                return try MoneyCalculations.quantity(money).scaled(by: ratio)
            }
            return try CostInventoryLot(
                lot: ScopedReference(spaceID: position.spaceID, id: lot.id),
                acquired: lot.basis.acquired, quantity: quantity, cost: cost)
        }
        return try CostBasisInventory(
            position: position, currency: currency, lots: retained,
            inputs: CapitalArithmetic.inputs(lots) + CapitalArithmetic.inputs(disposals))
    }

    public static func acquisitionCost(_ trade: Trade) throws -> ExactQuantity {
        guard trade.terms.side == .buy else { throw DomainValidationError.invalidValue("acquisition side") }
        return MoneyCalculations.quantity(try trade.terms.gross.adding(trade.terms.fees))
    }

    public static func dispose(
        _ trade: Trade, inventory: CostBasisInventory, policy: CostBasisPolicy,
        selected: [SpecificLotQuantity] = []
    ) throws -> CostBasisDisposal {
        guard trade.terms.side == .sell, trade.position == inventory.position,
            trade.metadata.state.hasFinancialEffect
        else { throw DomainValidationError.invalidValue("disposal trade") }
        try trade.terms.gross.require(currency: inventory.currency)
        let tradeReferences = Set(try CapitalArithmetic.inputs([trade]).map(\.reference))
        guard inventory.inputs.allSatisfy({ !tradeReferences.contains($0.reference) }) else {
            throw DomainValidationError.invalidValue("trade already disposed")
        }
        let allocations = try CostDisposalState.allocations(
            trade: trade, inventory: inventory, policy: policy, selected: selected)
        return try CostDisposalState.reduce(
            trade: trade, inventory: inventory, policy: policy, allocations: allocations)
    }

    public static func evaluate(
        _ request: CostBasisCalculationRequest, context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<CostBasisDisposal> {
        try context.requireCurrent(currentBasis)
        try request.trade.metadata.require(spaceID: context.basis.spaceID)
        guard request.trade.terms.date <= context.cutoff else {
            throw DomainValidationError.outOfRange("future disposal")
        }
        let captured = try context.capturing(request.inventory.inputs + CapitalArithmetic.inputs([request.trade]))
        let value = try dispose(
            request.trade, inventory: request.inventory, policy: request.policy, selected: request.selected)
        return try FinancialCalculationResult(
            context: captured, formula: "lot-cost-basis", value: value,
            gaps: value.disposedBasis == nil ? ["unknown disposed cost basis"] : [])
    }

    public static func split(_ inventory: CostBasisInventory, ratio: ExactDecimal) throws -> CostBasisInventory {
        guard ratio.isPositive else { throw DomainValidationError.outOfRange("lot split ratio") }
        return try CostBasisInventory(
            position: inventory.position, currency: inventory.currency,
            lots: inventory.lots.map { lot in
                try CostInventoryLot(
                    lot: lot.lot, acquired: lot.acquired,
                    quantity: lot.quantity.multiplied(by: ratio), cost: lot.cost)
            }, inputs: inventory.inputs)
    }
}
