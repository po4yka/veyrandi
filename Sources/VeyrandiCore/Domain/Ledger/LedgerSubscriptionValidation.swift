extension LedgerBook {
    func validateSubscriptions() throws {
        let owners = planning.subscriptions
        try PlanningValidation.unique(owners.map { $0.subscription.id })
        try PlanningValidation.unique(owners.map { $0.rule.id })
        try PlanningValidation.unique(owners.flatMap { $0.recurrences.map { $0.terms.id } })
        try PlanningValidation.unique(owners.flatMap { $0.terms.map(\.id) })
        try PlanningValidation.unique(owners.flatMap { $0.access.map(\.id) })
        try PlanningValidation.unique(owners.flatMap { $0.actualLinks.map(\.id) })
        let activeLinks = owners.filter { $0.subscription.metadata.state.hasFinancialEffect }
            .flatMap(\.actualLinks).filter { $0.metadata.state.hasFinancialEffect }
        try PlanningValidation.unique(activeLinks.map(\.actual.id))
        for value in owners {
            try value.subscription.metadata.require(spaceID: spaceID)
            if let reference = value.subscription.counterparty {
                guard let counterparty = catalog.counterparties.first(where: { $0.id == reference.id }) else {
                    throw DomainValidationError.missingReference("subscription counterparty")
                }
                let missingEffect = !counterparty.metadata.state.hasFinancialEffect
                if value.subscription.metadata.state.hasFinancialEffect && missingEffect {
                    throw DomainValidationError.invalidState("removed subscription counterparty")
                }
            }
        }
    }
}
