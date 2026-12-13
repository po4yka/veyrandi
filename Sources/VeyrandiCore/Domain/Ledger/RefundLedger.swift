extension LedgerBook {
    func validateRefundPurchases() throws {
        let refunds = events.filter { !$0.content.annotations.refundLinks.isEmpty }
        guard !refunds.isEmpty else { return }
        let links = refunds.flatMap(\.content.annotations.refundLinks)
        guard Set(links.map(\.id)).count == links.count else { throw DomainValidationError.duplicateIdentity }
        var purchases: [EntityID<EventComponent>: (EventComponent, FinancialDate)] = [:]
        for event in events {
            for part in event.components where part.purpose == .expense {
                purchases[part.id] = (part, event.dates.financialDate)
            }
        }
        for event in refunds where event.metadata.state.hasFinancialEffect {
            for link in event.content.annotations.refundLinks where link.metadata.state.hasFinancialEffect {
                guard let target = link.purchase else { continue }
                guard let (purchase, date) = purchases[target.id], let basis = link.allocation.coverageBasis else {
                    throw DomainValidationError.missingReference("refund purchase component")
                }
                try basis.purchaseMoney.require(currency: purchase.amount.currency)
                guard date <= event.dates.financialDate else { throw DomainValidationError.invalidValue("refund date") }
            }
        }
    }
}
