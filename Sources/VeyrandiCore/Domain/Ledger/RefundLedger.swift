extension LedgerEvent {
    func validateRefundOwners() throws {
        let links = content.annotations.refundLinks
        guard !links.isEmpty else { return }
        guard Set(links.map(\.id)).count == links.count else { throw DomainValidationError.duplicateIdentity }
        let groups = Dictionary(grouping: links, by: \.refund)
        for (refund, allocations) in groups {
            try refund.require(spaceID: metadata.spaceID)
            guard let component = components.first(where: { $0.id == refund.id && $0.purpose == .refund }) else {
                throw DomainValidationError.missingReference("refund component")
            }
            try RefundLink.validateAllocations(allocations, refund: refund, received: component.amount)
        }
    }
}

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

extension LedgerEvent {
    func removingRefundCoverage(of removed: Set<EntityID<EventComponent>>) throws -> LedgerEvent {
        let basis = content.annotations
        let links = basis.refundLinks.filter { $0.purchase.map { !removed.contains($0.id) } ?? true }
        guard links.count != basis.refundLinks.count else { return self }
        return try .init(
            id: id, metadata: metadata, dates: dates,
            content: .init(
                components: components, movements: movements, classifications: content.classifications,
                tagLinks: content.tagLinks,
                annotations: .init(
                    note: basis.note, conversionRates: basis.conversionRates,
                    transferTopology: basis.transferTopology, excludedFromReports: basis.excludedFromReports,
                    place: basis.place, settles: basis.settles, refundLinks: links)), bankImportRow: bankImportRow,
            origin: origin)
    }
}
