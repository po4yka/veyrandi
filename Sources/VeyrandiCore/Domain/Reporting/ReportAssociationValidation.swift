enum ReportAssociationValidation {
    static func validate(_ read: FinancialReportRead, index: ReportIndex) throws {
        let space = read.source.context.basis.spaceID
        let selection = read.query.selection
        let ledger = read.source.ledger
        try PlanningValidation.unique(read.associations.tags.map(\.id))
        try PlanningValidation.unique(read.associations.contexts.map(\.id))
        for tag in read.associations.tags { try tag.metadata.require(spaceID: space) }
        for context in read.associations.contexts { try context.metadata.require(spaceID: space) }
        let accounts = Set(ledger.accounts.map(\.id))
        let categories = Set(ledger.catalog.categories.map(\.id))
        let counterparties = Set(ledger.catalog.counterparties.map(\.id))
        let tags = Set(read.associations.tags.map(\.id))
        let contexts = Set(read.associations.contexts.map(\.id))
        guard selection.accounts.allSatisfy({ accounts.contains($0.id) }),
            selection.categories.allSatisfy({ categories.contains($0.id) }),
            selection.counterparties.allSatisfy({ counterparties.contains($0.id) }),
            selection.tags.allSatisfy({ tags.contains($0.id) }),
            selection.contexts.allSatisfy({ contexts.contains($0.id) })
        else { throw DomainValidationError.missingReference("report selection") }
        let unusable =
            read.associations.tags.contains {
                selection.tags.contains(.init(spaceID: space, id: $0.id)) && !$0.metadata.state.hasFinancialEffect
            }
            || read.associations.contexts.contains {
                selection.contexts.contains(.init(spaceID: space, id: $0.id)) && !$0.metadata.state.hasFinancialEffect
            }
        guard !unusable else { throw DomainValidationError.invalidState("trashed report selection") }
        try TagLink.validateUnique(read.tagLinks, events: ledger.events)
        // Only links of selected tags can change the result. A selected context must exist (checked above).
        for link in read.tagLinks where selection.tags.contains(link.tag) { try validateTag(link, index: index) }
    }

    /// A selected tag exists (checked by the caller); its link must point at an existing target.
    private static func validateTag(_ link: TagLink, index: ReportIndex) throws {
        let exists: Bool
        switch link.target {
        case .event(let ref): exists = index.eventsByID[ref.id] != nil
        case .component(let ref): exists = index.componentIDs.contains(ref.id)
        case .split(let ref): exists = index.splitIDs.contains(ref.id)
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
