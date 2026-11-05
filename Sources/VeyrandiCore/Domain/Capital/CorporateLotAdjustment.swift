public struct CorporateLotAdjustment: Hashable, Sendable {
    public let action: ScopedReference<CorporateAction>
    public let lots: [CostInventoryLot]
    public let basis: CorporateBasisTreatment
    /// The lot that this adjustment adds. Its record lets a later disposal name it, and it does not open by itself.
    public let addedLot: EntityID<CostLot>?
    public init(
        action: ScopedReference<CorporateAction>, lots: [CostInventoryLot], basis: CorporateBasisTreatment,
        addedLot: EntityID<CostLot>? = nil
    ) {
        self.action = action
        self.lots = lots
        self.basis = basis
        self.addedLot = addedLot
    }
}

extension CostBasisEngine {
    public static func corporateAction(
        _ inventory: CostBasisInventory, action: CorporateAction,
        adjustment: CorporateLotAdjustment
    ) throws -> CostBasisInventory {
        try action.metadata.require(spaceID: inventory.position.spaceID)
        guard action.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidValue("corporate action lifecycle")
        }
        guard adjustment.action == ScopedReference(spaceID: action.metadata.spaceID, id: action.id) else {
            throw DomainValidationError.missingReference("corporate lot action")
        }
        let oldQuantity = try inventory.lots.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
        let expected: ExactDecimal
        switch action.kind {
        case .conversion(_, let ratio), .split(let ratio): expected = try oldQuantity.multiplied(by: ratio)
        case .quantityAdjustment(_, let increase, let quantity):
            expected = try increase ? oldQuantity.adding(quantity) : oldQuantity.subtracting(quantity)
        case .distribution, .positionDistribution:
            throw DomainValidationError.invalidValue("distribution does not replace lots")
        }
        guard !expected.isNegative else { throw DomainValidationError.outOfRange("corporate quantity cap") }
        try requireAcquisitionDates(adjustment.lots, replacing: inventory, on: action.date)
        let replacement = try CostBasisInventory(
            position: inventory.position, currency: inventory.currency,
            lots: adjustment.lots, inputs: inventory.inputs + CapitalArithmetic.inputs([action]))
        let quantity = try replacement.lots.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
        guard quantity == expected else {
            throw DomainValidationError.invalidValue("corporate lot quantity conservation")
        }
        let previous = try totalCost(inventory)
        let desired = try treatmentCost(adjustment.basis, previous: previous, currency: inventory.currency)
        guard try totalCost(replacement) == desired else {
            throw DomainValidationError.invalidValue("corporate lot basis conservation")
        }
        return replacement
    }

    /// A reviewed lot cannot be acquired after the action, and a reused lot keeps its acquisition date.
    private static func requireAcquisitionDates(
        _ lots: [CostInventoryLot], replacing inventory: CostBasisInventory, on date: FinancialDate
    ) throws {
        for lot in lots {
            guard lot.acquired <= date else { throw DomainValidationError.outOfRange("replacement lot acquisition") }
            if let original = inventory.lots.first(where: { $0.lot == lot.lot }), original.acquired != lot.acquired {
                throw DomainValidationError.invalidValue("replacement lot acquisition")
            }
        }
    }

    private static func totalCost(_ inventory: CostBasisInventory) throws -> ExactQuantity? {
        var total = ExactQuantity(value: .zero, unit: .money(inventory.currency))
        for lot in inventory.lots where lot.quantity.isPositive {
            guard let cost = lot.cost else { return nil }
            total = try total.adding(cost)
        }
        return total
    }
    private static func treatmentCost(
        _ treatment: CorporateBasisTreatment, previous: ExactQuantity?,
        currency: Currency
    ) throws -> ExactQuantity? {
        switch treatment {
        case .preserve: return previous
        case .fraction(let fraction):
            try PlanningValidation.fraction(fraction)
            return try previous.map { try $0.scaled(by: ExactRational(fraction)) }
        case .unknown: return nil
        case .replacement(let cost):
            if let cost {
                try cost.unit.requireMatching(.money(currency))
                guard !cost.value.isNegative else { throw DomainValidationError.outOfRange("replacement basis") }
            }
            return cost
        }
    }
}
