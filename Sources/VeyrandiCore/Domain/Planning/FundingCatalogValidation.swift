extension PlanningCatalog {
    func validateAllocations(spaceID: SpaceID, units: [AccountUnit]) throws {
        try PlanningValidation.unique(allocations.map(\.id))
        let targetsByID = Dictionary(targets.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let unitIDs = Set(units.map(\.id))
        var records = FundingRecords(); records.targets = targets; records.allocations = allocations
        try records.validate(spaceID: spaceID)
        for allocation in allocations {
            guard targetsByID[allocation.target.id] != nil else {
                throw DomainValidationError.missingReference("funding target")
            }
            if case .accountUnit(let reference) = allocation.assignment.source, !unitIDs.contains(reference.id) {
                throw DomainValidationError.missingReference("funding source account unit")
            }
        }
    }
}
