struct LedgerExpenseLinks: Hashable, Sendable {
    private var events: Set<EntityID<LedgerEvent>> = []
    private var components: Set<EntityID<EventComponent>> = []
    private var services: [EntityID<EventComponent>: Int] = [:]

    init(planning: PlanningCatalog, capital: LedgerCapitalCatalog) {
        capture(planning)
        capture(capital)
    }

    private mutating func capture(_ planning: PlanningCatalog) {
        for use in planning.uses {
            if case .consumed(let reference) = use.kind { components.insert(reference.id) }
        }
        for (position, plan) in planning.subscriptions.enumerated() {
            components.formUnion(plan.actualLinks.lazy.map(\.actual.id))
            guard plan.subscription.profile.service != nil, plan.subscription.metadata.state.hasFinancialEffect
            else { continue }
            for link in plan.actualLinks where link.metadata.state.hasFinancialEffect {
                services[link.actual.id] = position
            }
        }
        for plan in planning.repeatingPayments {
            components.formUnion(plan.coverage.lazy.map(\.actualComponent.id))
            for occurrence in plan.occurrences {
                if case .actual(let reference) = occurrence.outcome { events.insert(reference.id) }
            }
        }
    }

    private mutating func capture(_ capital: LedgerCapitalCatalog) {
        for plan in capital.debts {
            for dated in plan.settlements {
                if case .payment(let actual) = dated.settlement.kind { components.insert(actual.id) }
                components.formUnion(dated.actualParts.lazy.map(\.component.id))
            }
        }
        for asset in capital.assets {
            for action in asset.actions {
                if case .positionDistribution(_, _, let cash) = action.kind { events.insert(cash.id) }
            }
        }
        for holding in capital.holdings {
            events.formUnion(holding.records.movements.lazy.compactMap { $0.definition.cashEvent?.id })
            events.formUnion(holding.records.trades.lazy.map(\.cashEvent.id))
            for selection in holding.records.cashSelections {
                components.formUnion(selection.components.lazy.map(\.id))
            }
        }
    }

    func servicePlan(paidBy component: EntityID<EventComponent>) -> Int? { services[component] }

    func includes(_ event: LedgerEvent) -> Bool {
        events.contains(event.id) || event.components.contains { components.contains($0.id) }
    }
}
