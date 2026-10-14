extension LedgerBook {
    func requireUniqueInvestmentActuals() throws {
        var used: Set<ScopedReference<EventComponent>> = []
        for plan in capital.holdings where plan.position.metadata.state.hasFinancialEffect {
            for trade in plan.records.trades where trade.metadata.state.hasFinancialEffect {
                guard let event = events.first(where: { $0.id == trade.cashEvent.id }) else {
                    throw DomainValidationError.missingReference("investment actual event")
                }
                let selection =
                    plan.records.cashSelections.first(where: { $0.trade.id == trade.id })?.components
                    ?? event.components.filter { [.assetPrincipal, .fee].contains($0.purpose) }
                    .map { ScopedReference<EventComponent>(spaceID: spaceID, id: $0.id) }
                for component in selection {
                    guard used.insert(component).inserted else {
                        throw DomainValidationError.invalidValue("investment actual component reused")
                    }
                }
            }
        }
    }
}
