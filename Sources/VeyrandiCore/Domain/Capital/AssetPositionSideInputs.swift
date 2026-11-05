extension AssetPositionInput {
    private var positionReference: ScopedReference<AssetPosition> {
        ScopedReference(spaceID: position.metadata.spaceID, id: position.id)
    }

    /// Every supplied cost and treatment must belong to an effective record of the right kind in this input.
    /// A mis-keyed value would otherwise be dropped silently and the holding would report a wrong basis.
    func requireSideInputKeys() throws {
        let movementIDs = Set(movements.filter { $0.metadata.state.hasFinancialEffect }.map(\.id))
        guard movementCosts.keys.allSatisfy(movementIDs.contains) else {
            throw DomainValidationError.invalidValue("movement cost key")
        }
        let effective = actions.filter { $0.metadata.state.hasFinancialEffect && $0.applies(to: positionReference) }
        let increaseIDs = Set(
            effective.filter {
                if case .quantityAdjustment(_, true, _) = $0.kind { return true }
                return false
            }.map(\.id))
        guard adjustmentCosts.keys.allSatisfy(increaseIDs.contains) else {
            throw DomainValidationError.invalidValue("adjustment cost key")
        }
        let targets = effective.compactMap { action -> ScopedReference<Asset>? in
            if case .conversion(let target, _) = action.kind { return target }
            return nil
        }
        let assets = Set([position.asset] + targets)
        let treatableIDs = Set(
            effective.filter { action in
                guard assets.contains(action.asset) else { return false }
                switch action.kind {
                case .conversion, .quantityAdjustment(_, false, _): return true
                case .split, .distribution, .positionDistribution, .quantityAdjustment: return false
                }
            }.map(\.id))
        guard basisTreatments.keys.allSatisfy(treatableIDs.contains) else {
            throw DomainValidationError.invalidValue("basis treatment key")
        }
    }

    /// The records a calculation captures for this input, including every supplied cost and treatment,
    /// so a change of a side value changes the captured evidence.
    func capturedRecords() throws -> [CalculationInputRevision] {
        try CapitalArithmetic.inputs([position]) + CapitalArithmetic.inputs([asset]) + CapitalArithmetic.inputs(events)
            + CapitalArithmetic.inputs(accountUnits)
            + movements.map { movement in
                try FinancialInputCapture.record(
                    ScopedReference(spaceID: movement.metadata.spaceID, id: movement.id),
                    metadata: movement.metadata,
                    values: movementCosts[movement.id].map { [.exact(name: "suppliedCost", value: $0)] } ?? [])
            }
            + actions.map { action in
                try FinancialInputCapture.record(
                    ScopedReference(spaceID: action.metadata.spaceID, id: action.id),
                    metadata: action.metadata, values: sideValues(of: action))
            }
    }

    private func sideValues(of action: CorporateAction) -> [CalculationInputValue] {
        var values: [CalculationInputValue] = []
        if let cost = adjustmentCosts[action.id] { values.append(.money(name: "adjustmentCost", value: cost)) }
        switch basisTreatments[action.id] {
        case .preserve: values.append(.label(name: "basisTreatment", value: "preserve"))
        case .fraction(let fraction):
            values += [
                .label(name: "basisTreatment", value: "fraction"), .quantity(name: "basisFraction", value: fraction),
            ]
        case .replacement(let cost):
            values.append(.label(name: "basisTreatment", value: "replacement"))
            if let cost { values.append(.exact(name: "replacementBasis", value: cost)) }
        case .unknown: values.append(.label(name: "basisTreatment", value: "unknown"))
        case nil: break
        }
        return values
    }
}
