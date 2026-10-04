enum FundingReassignmentValidation {
    static func validate(_ records: FundingRecords) throws {
        try PlanningValidation.unique(records.reassignments.map(\.use))
        try PlanningValidation.unique(records.reassignments.map(\.destination))
        let byUse = Dictionary(uniqueKeysWithValues: records.reassignments.map { ($0.use, $0.destination) })
        for use in records.uses {
            guard case .reassigned(let target, _) = use.kind else {
                guard byUse[use.id] == nil else { throw DomainValidationError.invalidValue("unexpected reassignment") }
                continue
            }
            guard let destination = byUse[use.id],
                let allocation = records.allocations.first(where: { $0.id == destination }),
                let original = records.allocations.first(where: { $0.id == use.allocation.id }),
                allocation.id != original.id, allocation.target == target,
                allocation.assignment.money == use.money,
                allocation.assignment.source == original.assignment.source,
                allocation.assignment.protected == original.assignment.protected,
                allocation.metadata.state.hasFinancialEffect == use.metadata.state.hasFinancialEffect
            else { throw DomainValidationError.invalidValue("reassignment destination") }
        }
        guard records.reassignments.allSatisfy({ link in records.uses.contains(where: { $0.id == link.use }) }) else {
            throw DomainValidationError.missingReference("reassignment use")
        }
    }
}
