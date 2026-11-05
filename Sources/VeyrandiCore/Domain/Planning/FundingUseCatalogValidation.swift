extension PlanningCatalog {
    /// Retained accounting can develop a shortage; structural links remain mandatory.
    func validateUses(spaceID: SpaceID, events: [LedgerEvent]) throws {
        try PlanningValidation.unique(uses.map(\.id))
        let allocationIDs = Set(allocations.map(\.id))
        let components = Set(events.flatMap { $0.components.map(\.id) })
        for use in uses {
            try use.metadata.require(spaceID: spaceID)
            guard allocationIDs.contains(use.allocation.id) else {
                throw DomainValidationError.missingReference("funding use allocation")
            }
            switch use.kind {
            case .consumed(let reference):
                guard components.contains(reference.id) else {
                    throw DomainValidationError.missingReference("funding consumption actual")
                }
            case .released: break
            case .reassigned: break
            }
        }
        var records = FundingRecords()
        records.allocations = allocations; records.uses = uses; records.reassignments = reassignments
        try FundingReassignmentValidation.validate(records)
        for allocation in allocations {
            _ = try allocation.remaining(after: uses.filter { $0.allocation.id == allocation.id })
        }
    }
}
