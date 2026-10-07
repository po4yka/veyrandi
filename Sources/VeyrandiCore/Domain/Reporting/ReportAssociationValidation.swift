enum ReportAssociationValidation {
    static func validate(_ read: FinancialReportRead) throws {
        let space = read.source.context.basis.spaceID
        let selection = read.query.selection
        let ledger = read.source.ledger
        try PlanningValidation.unique(read.associations.tags.map(\.id))
        try PlanningValidation.unique(read.associations.contexts.map(\.id))
        for tag in read.associations.tags { try tag.metadata.require(spaceID: space) }
        for context in read.associations.contexts { try context.metadata.require(spaceID: space) }
        guard selection.accounts.allSatisfy({ ref in ledger.accounts.contains { $0.id == ref.id } }),
            selection.categories.allSatisfy({ ref in ledger.catalog.categories.contains { $0.id == ref.id } }),
            selection.counterparties.allSatisfy({ ref in ledger.catalog.counterparties.contains { $0.id == ref.id } }),
            selection.tags.allSatisfy({ ref in read.associations.tags.contains { $0.id == ref.id } }),
            selection.contexts.allSatisfy({ ref in read.associations.contexts.contains { $0.id == ref.id } })
        else { throw DomainValidationError.missingReference("report selection") }
        let unusable =
            read.associations.tags.contains {
                selection.tags.contains(.init(spaceID: space, id: $0.id)) && !$0.metadata.state.hasFinancialEffect
            }
            || read.associations.contexts.contains {
                selection.contexts.contains(.init(spaceID: space, id: $0.id)) && !$0.metadata.state.hasFinancialEffect
            }
        guard !unusable else { throw DomainValidationError.invalidState("trashed report selection") }
        // Only links of selected tags can change the result. A selected context must exist (checked above).
        for link in read.tagLinks where selection.tags.contains(link.tag) { try validateTag(link, read: read) }
    }

    private static func validateTag(_ link: TagLink, read: FinancialReportRead) throws {
        guard read.associations.tags.contains(where: { $0.id == link.tag.id }) else {
            throw DomainValidationError.missingReference("report tag")
        }
        let events = read.source.ledger.events
        let exists: Bool
        switch link.target {
        case .event(let ref): exists = events.contains { $0.id == ref.id }
        case .component(let ref): exists = events.contains { $0.components.contains { $0.id == ref.id } }
        case .split(let ref): exists = events.contains { $0.content.classifications.contains { $0.id == ref.id } }
        }
        guard exists else { throw DomainValidationError.missingReference("report tag target") }
    }

    static func capturedContext(_ read: FinancialReportRead) throws -> FinancialCalculationContext {
        let space = read.source.context.basis.spaceID
        let records =
            read.associations.tags.map {
                FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.associations.contexts.map {
                FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.contextLinks.map {
                FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
        return try read.source.context.capturing(records)
    }
}
