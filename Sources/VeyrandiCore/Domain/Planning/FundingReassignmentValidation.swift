enum FundingReassignmentValidation {
    static func validate(_ records: FundingRecords) throws {
        try PlanningValidation.unique(records.reassignments.map(\.use))
        try PlanningValidation.unique(records.reassignments.map(\.destination))
        let byUse = Dictionary(uniqueKeysWithValues: records.reassignments.map { ($0.use, $0.destination) })
        let allocations = Dictionary(records.allocations.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let useIDs = Set(records.uses.map(\.id))
        for use in records.uses {
            guard case .reassigned(let target, _) = use.kind else {
                guard byUse[use.id] == nil else { throw DomainValidationError.invalidValue("unexpected reassignment") }
                continue
            }
            guard let destination = byUse[use.id],
                let allocation = allocations[destination], let original = allocations[use.allocation.id],
                allocation.id != original.id, allocation.target == target,
                allocation.assignment.money == use.money,
                allocation.assignment.source == original.assignment.source,
                allocation.assignment.protected == original.assignment.protected,
                allocation.metadata.state.hasFinancialEffect == use.metadata.state.hasFinancialEffect
            else { throw DomainValidationError.invalidValue("reassignment destination") }
        }
        guard records.reassignments.allSatisfy({ useIDs.contains($0.use) }) else {
            throw DomainValidationError.missingReference("reassignment use")
        }
    }
}
