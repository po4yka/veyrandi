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
        for link in read.tagLinks { try validateTag(link, read: read) }
        try TagLink.validateUnique(read.tagLinks, events: ledger.events)
        for link in read.contextLinks {
            guard read.associations.contexts.contains(where: { $0.id == link.context.id }) else {
                throw DomainValidationError.missingReference("report context")
            }
        }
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
            try read.associations.tags.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.associations.contexts.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.contextLinks.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
        return try read.source.context.capturing(records)
    }
}
