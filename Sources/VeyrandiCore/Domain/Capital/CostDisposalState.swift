import Foundation

enum CostDisposalState {
    static func allocations(
        trade: Trade, inventory: CostBasisInventory, policy: CostBasisPolicy,
        selected: [SpecificLotQuantity]
    ) throws -> [SpecificLotQuantity] {
        guard inventory.lots.filter({ $0.quantity.isPositive }).allSatisfy({ $0.acquired <= trade.terms.date }) else {
            throw DomainValidationError.outOfRange("future inventory acquisition")
        }
        if policy == .selectedLots {
            try PlanningValidation.unique(selected.map(\.lot))
            let total = try selected.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
            guard total == trade.terms.quantity else {
                throw DomainValidationError.invalidValue("selected disposal quantity")
            }
            return selected
        }
        guard selected.isEmpty else { throw DomainValidationError.invalidValue("unexpected selected lots") }
        let ordered = inventory.lots.sorted {
            $0.acquired == $1.acquired
                ? $0.lot.id.rawValue.uuidString < $1.lot.id.rawValue.uuidString : $0.acquired < $1.acquired
        }
        var remaining = trade.terms.quantity
        var allocations: [SpecificLotQuantity] = []
        for lot in ordered where !remaining.isZero {
            let quantity = min(remaining, lot.quantity)
            if quantity.isPositive { allocations.append(try SpecificLotQuantity(lot: lot.lot, quantity: quantity)) }
            remaining = try remaining.subtracting(quantity)
        }
        guard remaining.isZero else { throw DomainValidationError.outOfRange("inventory oversale") }
        return allocations
    }

    static func reduce(
        trade: Trade, inventory: CostBasisInventory, policy: CostBasisPolicy,
        allocations: [SpecificLotQuantity]
    ) throws -> CostBasisDisposal {
        let held = Set(inventory.lots.map(\.lot))
        for allocation in allocations {
            try allocation.lot.require(spaceID: inventory.position.spaceID)
            guard held.contains(allocation.lot) else {
                throw DomainValidationError.missingReference("selected disposal lot")
            }
        }
        let soldByLot = Dictionary(allocations.map { ($0.lot, $0.quantity) }, uniquingKeysWith: { first, _ in first })
        let average = policy == .average ? try averageCost(inventory) : nil
        var disposed = ExactQuantity(value: .zero, unit: .money(inventory.currency))
        var known = true
        let lots = try inventory.lots.map { lot in
            let sold = soldByLot[lot.lot] ?? .zero
            guard sold.isPositive else {
                // A lot that the disposal does not touch keeps its quantity. Only the average policy revalues it.
                guard policy == .average else { return lot }
                return try CostInventoryLot(
                    lot: lot.lot, acquired: lot.acquired, quantity: lot.quantity,
                    cost: Self.cost(of: lot, policy: policy, average: average, sold: sold))
            }
            let remaining = try lot.quantity.subtracting(sold)
            guard !remaining.isNegative else { throw DomainValidationError.outOfRange("selected lot cap") }
            let cost = try Self.cost(of: lot, policy: policy, average: average, sold: sold)
            let removed = try cost.map { quantity in
                guard !lot.quantity.isZero else { return quantity }
                return try quantity.scaled(by: ExactRational(sold).divided(by: ExactRational(lot.quantity)))
            }
            if let removed { disposed = try disposed.adding(removed) } else { known = false }
            return try CostInventoryLot(
                lot: lot.lot, acquired: lot.acquired, quantity: remaining,
                cost: cost.map { try $0.subtracting(removed ?? $0) })
        }
        let proceeds = MoneyCalculations.quantity(try trade.terms.gross.subtracting(trade.terms.fees))
        return try CostBasisDisposal(
            trade: trade, previousInventory: inventory, policy: policy,
            inventory: CostBasisInventory(
                position: inventory.position,
                currency: inventory.currency, lots: lots,
                inputs: inventory.inputs + CapitalArithmetic.inputs([trade])), allocations: allocations,
            disposedBasis: known ? disposed : nil, netProceeds: proceeds,
            realizedGain: known ? proceeds.subtracting(disposed) : nil)
    }

    /// The cost of a lot before the disposal. The average policy values every lot at the average cost. When an
    /// unknown cost leaves the average undefined, a lot that the disposal does not touch keeps its own cost.
    private static func cost(
        of lot: CostInventoryLot, policy: CostBasisPolicy, average: ExactQuantity?, sold: ExactDecimal
    ) throws -> ExactQuantity? {
        guard policy == .average else { return lot.cost }
        if let average { return try average.scaled(by: ExactRational(lot.quantity)) }
        return sold.isPositive ? nil : lot.cost
    }

    private static func averageCost(_ inventory: CostBasisInventory) throws -> ExactQuantity? {
        var quantity = ExactDecimal.zero
        var cost = ExactQuantity(value: .zero, unit: .money(inventory.currency))
        for lot in inventory.lots where lot.quantity.isPositive {
            guard let basis = lot.cost else { return nil }
            quantity = try quantity.adding(lot.quantity)
            cost = try cost.adding(basis)
        }
        guard quantity.isPositive else { return nil }
        return try cost.scaled(by: ExactRational.one.divided(by: ExactRational(quantity)))
    }
}
