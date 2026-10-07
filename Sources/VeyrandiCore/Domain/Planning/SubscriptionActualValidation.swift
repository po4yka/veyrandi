extension SubscriptionCostEngine {
    static func validateActualLinks(_ input: SubscriptionCostInput, context: FinancialCalculationContext) throws {
        let links = input.records.actualLinks
        try PlanningValidation.unique(links.map(\.id))
        try PlanningValidation.unique(input.records.subscriptions.map(\.id))
        var subscriptions = Dictionary(uniqueKeysWithValues: input.records.subscriptions.map { ($0.id, $0) })
        if let retained = subscriptions[input.subscription.id], retained != input.subscription {
            throw DomainValidationError.conflict
        }
        subscriptions[input.subscription.id] = input.subscription
        let parts = input.ledger.events.flatMap(\.components)
        let actuals = Dictionary(uniqueKeysWithValues: parts.map { ($0.id, $0) })
        for link in links {
            try link.metadata.require(spaceID: context.basis.spaceID)
            guard let owner = subscriptions[link.subscription.id] else {
                throw DomainValidationError.missingReference("subscription actual owner")
            }
            try owner.metadata.require(spaceID: context.basis.spaceID)
            guard let actual = actuals[link.actual.id] else {
                throw DomainValidationError.missingReference("subscription actual")
            }
            // A link without financial effect needs a known owner and actual only; so does a link of another
            // subscription, whose own evaluation checks its association.
            guard link.metadata.state.hasFinancialEffect, link.subscription.id == input.subscription.id else {
                continue
            }
            guard
                actual.metadata.state.hasFinancialEffect, owner.metadata.state.hasFinancialEffect,
                [.expense, .fee, .refund].contains(actual.purpose),
                owner.counterparty == nil || actual.counterparty == owner.counterparty
            else {
                throw DomainValidationError.invalidValue("subscription actual association")
            }
        }
        let grouped = Dictionary(grouping: links.filter { $0.metadata.state.hasFinancialEffect }, by: \.actual)
        for (reference, selected) in grouped {
            guard let actual = actuals[reference.id] else {
                throw DomainValidationError.missingReference("subscription charge")
            }
            let sum = try PlanningValidation.total(selected.map(\.share), currency: actual.amount.currency)
            guard sum.amount <= actual.amount.amount else {
                throw DomainValidationError.outOfRange("subscription charge allocation")
            }
        }
    }
    static func includeActuals(
        _ input: SubscriptionCostInput, context: FinancialCalculationContext,
        state: inout SubscriptionCostState
    ) throws {
        try validateActualLinks(input, context: context)
        let selected = input.records.actualLinks.filter {
            $0.metadata.state.hasFinancialEffect && $0.subscription.id == input.subscription.id
        }
        let amounts = Dictionary(grouping: selected, by: \.actual.id)
        for event in input.ledger.events where event.metadata.state.hasFinancialEffect {
            guard input.period.contains(event.dates.financialDate), event.dates.financialDate <= context.cutoff else {
                continue
            }
            for part in event.components {
                guard let links = amounts[part.id] else { continue }
                let money = try PlanningValidation.total(links.map(\.share), currency: part.amount.currency)
                try state.actual(money, refund: part.purpose == .refund)
            }
        }
    }
}
