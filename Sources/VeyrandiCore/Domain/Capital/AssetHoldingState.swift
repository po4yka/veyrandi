import Foundation

struct AssetHoldingState {
    let input: AssetPositionInput
    var asset: ScopedReference<Asset>
    var quantity: ExactDecimal
    var basis: ExactQuantity?
    var distributions: [HoldingDistribution] = []
    var gaps: [String] = []
    var asOf: FinancialDate

    init(input: AssetPositionInput) {
        self.input = input
        asOf = input.position.basis.asOf
        if input.position.basis.cost == nil && input.position.basis.quantity.isPositive {
            gaps.append("unknown opening basis")
        }
        asset = input.position.asset
        quantity = input.position.basis.quantity
        basis = input.position.basis.cost.map(MoneyCalculations.quantity)
    }
    func value(context: FinancialCalculationContext) -> AssetHolding {
        AssetHolding(
            context: context, input: input, asOf: asOf, asset: asset, quantity: quantity,
            ownership: input.position.basis.ownership,
            currentBasis: basis, distributions: distributions)
    }
    mutating func reduce(to cutoff: FinancialDate) throws {
        asOf = cutoff
        let dates = Set(input.movements.map { $0.definition.date } + input.actions.map(\.date)).sorted()
        for date in dates where date > input.position.basis.asOf && date <= cutoff {
            // Dates carry no time of day. Actions see the start-of-day quantity, increases apply before
            // decreases so a same-day buy and sell never oversells, and the record ID only breaks ties.
            let startQuantity = quantity
            let actions = input.actions.filter {
                $0.date == date && $0.metadata.state.hasFinancialEffect && $0.asset == asset
                    && $0.applies(to: positionReference)
            }.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
            guard actions.filter(\.kind.changesQuantity).count <= 1 else {
                throw DomainValidationError.invalidValue("same-day corporate actions")
            }
            for action in actions { try apply(action, startQuantity: startQuantity) }
            let movements = input.movements.filter {
                $0.definition.date == date && $0.metadata.state.hasFinancialEffect
            }.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
            for movement in movements where movement.definition.kind.isIncrease { try apply(movement) }
            for movement in movements where !movement.definition.kind.isIncrease { try apply(movement) }
        }
        try requirePrecision(quantity)
    }

    /// The target asset of a conversion has no definition in the input, so its quantities are not checked.
    private func requirePrecision(_ quantity: ExactDecimal) throws {
        guard asset == input.position.asset else { return }
        try input.asset.definition.requireQuantity(quantity)
    }
    private mutating func apply(_ movement: AssetMovement) throws {
        let increase = movement.definition.kind.isIncrease
        try requirePrecision(movement.definition.quantity)
        let oldQuantity = quantity
        quantity =
            try increase
            ? quantity.adding(movement.definition.quantity)
            : quantity.subtracting(movement.definition.quantity)
        guard !quantity.isNegative else { throw DomainValidationError.outOfRange("holding oversale") }
        if quantity.isZero {
            try clearBasis(supplied: input.movementCosts[movement.id])
        } else if let cost = input.movementCosts[movement.id], oldQuantity.isZero && increase {
            guard !cost.value.isNegative else { throw DomainValidationError.outOfRange("movement basis") }
            basis = cost
        } else if let cost = input.movementCosts[movement.id], let previous = basis {
            guard !cost.value.isNegative else { throw DomainValidationError.outOfRange("movement basis") }
            basis = try increase ? previous.adding(cost) : previous.subtracting(cost)
            guard !(basis?.value.isNegative ?? false) else {
                throw DomainValidationError.outOfRange("movement basis cap")
            }
        } else if !increase, input.position.basis.costPolicy == .average, let previous = basis {
            // Only the average policy has a basis per unit; lot policies need lot data that a holding lacks.
            basis = try previous.scaled(by: ExactRational(quantity).divided(by: ExactRational(oldQuantity)))
        } else {
            basis = nil
            gaps.append("movement cost not supplied")
        }
    }
    /// Nothing remains, so no basis remains. A supplied cost must equal the basis it removes.
    private mutating func clearBasis(supplied cost: ExactQuantity?) throws {
        if let previous = basis {
            if let cost, cost != previous { throw DomainValidationError.invalidValue("movement basis") }
            basis = ExactQuantity(value: .zero, unit: previous.unit)
        } else if let cost {
            basis = ExactQuantity(value: .zero, unit: cost.unit)
        }
    }
    private var positionReference: ScopedReference<AssetPosition> {
        ScopedReference(spaceID: input.position.metadata.spaceID, id: input.position.id)
    }
    private mutating func apply(_ action: CorporateAction, startQuantity: ExactDecimal) throws {
        switch action.kind {
        case .split(let ratio): quantity = try quantity.multiplied(by: ratio)
        case .conversion(let target, let ratio):
            quantity = try quantity.multiplied(by: ratio)
            asset = target
            try applyTreatment(action, missingGap: "unknown conversion basis")
        case .distribution(let perUnit):
            guard startQuantity.isPositive else { break }
            let owned = try ExactRational(startQuantity).multiplied(by: ExactRational(input.position.basis.ownership))
            distributions.append(
                HoldingDistribution(
                    date: action.date, value: try MoneyCalculations.quantity(perUnit).scaled(by: owned)))
        case .positionDistribution(_, let amount, _):
            distributions.append(
                HoldingDistribution(date: action.date, value: MoneyCalculations.quantity(amount)))
        case .quantityAdjustment(_, let increase, let amount):
            try adjust(action, increase: increase, amount: amount)
        }
    }

    /// One treatment switch serves conversions and quantity adjustment decreases.
    private mutating func applyTreatment(_ action: CorporateAction, missingGap: String) throws {
        switch input.basisTreatments[action.id] {
        case .preserve: break
        case .fraction(let fraction):
            try PlanningValidation.fraction(fraction)
            basis = try basis.map { try $0.scaled(by: ExactRational(fraction)) }
        case .replacement(let cost):
            if let cost {
                guard case .money = cost.unit, !cost.value.isNegative else {
                    throw DomainValidationError.invalidValue("replacement asset basis")
                }
                if let basis { try basis.unit.requireMatching(cost.unit) }
            }
            basis = cost
            if cost == nil { gaps.append("unknown replacement basis") }
        case .unknown, nil:
            basis = nil
            gaps.append(missingGap)
        }
    }
    private mutating func adjust(_ action: CorporateAction, increase: Bool, amount: ExactDecimal) throws {
        let old = quantity
        try requirePrecision(amount)
        quantity = try increase ? quantity.adding(amount) : quantity.subtracting(amount)
        guard !quantity.isNegative else { throw DomainValidationError.outOfRange("corporate quantity") }
        if increase {
            guard let cost = input.adjustmentCosts[action.id], old.isZero || basis != nil else {
                basis = nil
                gaps.append("unknown adjustment basis")
                return
            }
            try PlanningValidation.nonnegative(cost)
            let added = MoneyCalculations.quantity(cost)
            if let previous = basis, !old.isZero { basis = try previous.adding(added) } else { basis = added }
        } else if quantity.isZero {
            try clearBasis(supplied: nil)
        } else {
            try applyTreatment(action, missingGap: "unknown adjustment basis")
        }
    }
}
