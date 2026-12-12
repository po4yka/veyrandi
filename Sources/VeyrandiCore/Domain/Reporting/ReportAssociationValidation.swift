enum ReportAssociationValidation {
    static func validate(_ read: FinancialReportRead, index: ReportIndex) throws {
        let space = read.source.context.basis.spaceID
        let selection = read.query.selection
        let ledger = read.source.ledger
        try DomainValidation.unique(read.associations.tags.map(\.id))
        try DomainValidation.unique(read.associations.contexts.map(\.id))
        for tag in read.associations.tags { try tag.metadata.require(spaceID: space) }
        for context in read.associations.contexts { try context.metadata.require(spaceID: space) }
        let accounts = Set(ledger.accounts.map(\.id))
        let categories = Set(ledger.catalog.categories.map(\.id))
        let counterparties = Set(ledger.catalog.counterparties.map(\.id))
        let tags = Set(read.associations.tags.map(\.id))
        let contexts = Set(read.associations.contexts.map(\.id))
        guard selection.accounts.allSatisfy({ accounts.contains($0.id) }),
            selection.units.allSatisfy({ index.accountByUnit[$0.id] != nil }),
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
        if !read.tagLinks.isEmpty { try TagLink.validateUnique(read.tagLinks, events: ledger.events) }
        for link in read.tagLinks where selection.tags.contains(link.tag) { try validateTag(link, ledger: ledger) }
    }

    private static func validateTag(_ link: TagLink, ledger: LedgerBook) throws {
        let exists: Bool
        switch link.target {
        case .event(let ref): exists = ledger.event(id: ref.id) != nil
        case .component(let ref): exists = ledger.index.components[ref.id] != nil
        case .split(let ref): exists = ledger.index.splits[ref.id] != nil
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
        return try read.source.context.capturingLedger(records)
    }
}
