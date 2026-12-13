import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateTemplate(_ value: EntryTemplate, at instant: Date) throws {
        let old = templates.first { $0.id == value.id }
        templates.upsert(
            try .init(
                id: value.id,
                metadata: revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant),
                name: value.name, currency: value.currency, candidate: value.candidate, details: value.details),
            id: \.id)
    }
}

extension LedgerBook {
    func validateTemplates() throws {
        guard Set(catalog.templates.map(\.id)).count == catalog.templates.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for value in catalog.templates {
            try value.metadata.require(spaceID: spaceID)
            if let reference = value.candidate.accountUnit {
                guard let unit = units.first(where: { $0.id == reference.id }) else {
                    throw DomainValidationError.missingReference("template account")
                }
                guard unit.currency == value.currency else { throw DomainValidationError.currencyMismatch }
            }
            if let reference = value.candidate.category {
                guard catalog.categories.contains(where: { $0.id == reference.id }) else {
                    throw DomainValidationError.missingReference("template category")
                }
            }
            let associations = value.details.associations
            if let reference = associations.counterparty {
                guard catalog.counterparties.contains(where: { $0.id == reference.id }) else {
                    throw DomainValidationError.missingReference("template payee")
                }
            }
            guard associations.tags.allSatisfy({ reference in catalog.tags.contains { $0.id == reference.id } }) else {
                throw DomainValidationError.missingReference("template tag")
            }
        }
    }
}
