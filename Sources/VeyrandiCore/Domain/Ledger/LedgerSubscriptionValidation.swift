extension LedgerBook {
    func validateSubscriptions() throws {
        let owners = planning.subscriptions
        try DomainValidation.unique(owners.map { $0.subscription.id })
        try DomainValidation.unique(owners.map { $0.rule.id })
        try DomainValidation.unique(owners.flatMap { $0.recurrences.map { $0.terms.id } })
        try DomainValidation.unique(owners.flatMap { $0.terms.map(\.id) })
        try DomainValidation.unique(owners.flatMap { $0.access.map(\.id) })
        try DomainValidation.unique(owners.flatMap { $0.actualLinks.map(\.id) })
        let activeLinks = owners.filter { $0.subscription.metadata.state.hasFinancialEffect }
            .flatMap(\.actualLinks).filter { $0.metadata.state.hasFinancialEffect }
        try DomainValidation.unique(activeLinks.map(\.actual.id))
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

    public func effectiveActualLinks(for plan: SubscriptionPlan) -> [SubscriptionActualLink] {
        guard plan.subscription.metadata.state.hasFinancialEffect else { return [] }
        return plan.actualLinks.filter { link in
            guard link.metadata.state.hasFinancialEffect, link.actual.spaceID == spaceID,
                let event = event(containing: link.actual.id), event.metadata.state.hasFinancialEffect,
                let part = event.components.first(where: { $0.id == link.actual.id })
            else { return false }
            return plan.acceptsCharge(part) && link.share.currency == part.amount.currency
                && link.share.amount <= part.amount.amount
        }
    }
}
