extension PlanDepositState {
    func validateSettlementCaps() throws {
        let exposures = Dictionary(uniqueKeysWithValues: input.records.exposures.map { ($0.id, $0) })
        let active = input.records.depositSettlements.filter { $0.metadata.state.hasFinancialEffect }
        var assigned: [PlanDepositAllocation: [Money]] = [:]
        for settlement in input.records.depositSettlements {
            try settlement.metadata.require(spaceID: context.basis.spaceID)
            guard let exposure = exposures[settlement.basis.exposure.id],
                let actual = actuals[settlement.basis.actual.id]
            else {
                throw DomainValidationError.missingReference("deposit settlement")
            }
            let expected: ComponentPurpose = settlement.basis.kind == .returned ? .depositReturn : .retainedDeposit
            guard actual.purpose == expected,
                !settlement.metadata.state.hasFinancialEffect || exposure.metadata.state.hasFinancialEffect
            else {
                throw DomainValidationError.invalidValue("deposit settlement classification")
            }
            if settlement.metadata.state.hasFinancialEffect {
                let key = PlanDepositAllocation(cost: exposure.cost, actual: settlement.basis.actual)
                assigned[key, default: []].append(settlement.basis.share)
            }
        }
        let actualGroups = Dictionary(grouping: active, by: \.basis.actual)
        for (reference, settlements) in actualGroups {
            guard let actual = actuals[reference.id] else {
                throw DomainValidationError.missingReference("deposit settlement actual")
            }
            let sum = try PlanningValidation.total(settlements.map(\.basis.share), currency: actual.amount.currency)
            guard sum.amount <= actual.amount.amount else {
                throw DomainValidationError.outOfRange("deposit settlement cap")
            }
        }
        try validatePlanShares(assigned)
    }
    func validatePlanShares(_ assigned: [PlanDepositAllocation: [Money]]) throws {
        let active = input.records.links.filter { $0.metadata.state.hasFinancialEffect }
        let grouped = Dictionary(grouping: active, by: { PlanDepositAllocation(cost: $0.cost, actual: $0.actual) })
        for (key, shares) in assigned {
            guard let actual = actuals[key.actual.id] else {
                throw DomainValidationError.missingReference("deposit source")
            }
            let settled = try PlanningValidation.total(shares, currency: actual.amount.currency)
            let linked = try PlanningValidation.total(
                grouped[key]?.map(\.share) ?? [], currency: actual.amount.currency)
            guard settled == linked else { throw DomainValidationError.invalidValue("deposit settlement allocation") }
        }
        let costs = Set(input.records.exposures.filter { $0.metadata.state.hasFinancialEffect }.map(\.cost))
        for (key, links) in grouped where costs.contains(key.cost) {
            guard let part = actuals[key.actual.id], [.depositReturn, .retainedDeposit].contains(part.purpose) else {
                continue
            }
            let linked = try PlanningValidation.total(links.map(\.share), currency: part.amount.currency)
            let settled = try PlanningValidation.total(assigned[key] ?? [], currency: part.amount.currency)
            guard linked == settled else {
                throw DomainValidationError.invalidValue("missing deposit settlement allocation")
            }
        }
    }
}
