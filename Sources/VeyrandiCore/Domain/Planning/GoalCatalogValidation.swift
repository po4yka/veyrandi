extension PlanningCatalog {
    func validateGoals(spaceID: SpaceID, units: [AccountUnit]) throws {
        try validateAllocations(spaceID: spaceID, units: units)
        try PlanningValidation.unique(targets.map(\.id))
        try PlanningValidation.unique(goals.map(\.id))
        let targetIDs = Set(targets.map(\.id))
        let unitIDs = Set(units.map(\.id))
        for target in targets {
            try target.metadata.require(spaceID: spaceID)
            if case .recurring = target.definition.policy {
                throw DomainValidationError.missingReference("funding recurrence owner")
            }
        }
        for goal in goals {
            try goal.metadata.require(spaceID: spaceID)
            guard targetIDs.contains(goal.target.id) else {
                throw DomainValidationError.missingReference("goal funding target")
            }
            if let account = goal.account, !unitIDs.contains(account.id) {
                throw DomainValidationError.missingReference("goal account unit")
            }
            guard goal.image == nil else { throw DomainValidationError.missingReference("goal image owner") }
        }
    }
}
