import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateRule(_ value: ClassificationRule, at instant: Date) throws {
        let old = rules.first { $0.id == value.id }
        let metadata = try revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        rules.upsert(
            try .init(
                id: value.id, metadata: metadata, rank: value.rank, conditions: value.conditions, action: value.action),
            id: \.id)
    }
}

extension LedgerBook {
    func validateRules() throws {
        guard Set(catalog.rules.map(\.id)).count == catalog.rules.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let categoryIDs = Set(catalog.categories.map(\.id))
        let tagIDs = Set(catalog.tags.map(\.id))
        let accountIDs = Set(accounts.map(\.id))
        let unitIDs = Set(units.map(\.id))
        let payeeIDs = Set(catalog.counterparties.map(\.id))
        for rule in catalog.rules {
            try rule.metadata.require(spaceID: spaceID)
            if let unit = rule.action.accountUnit, !unitIDs.contains(unit.id) {
                throw DomainValidationError.missingReference("rule account unit")
            }
            if let category = rule.action.category, !categoryIDs.contains(category.id) {
                throw DomainValidationError.missingReference("rule category")
            }
            guard rule.action.tags.allSatisfy({ tagIDs.contains($0.id) }) else {
                throw DomainValidationError.missingReference("rule tag")
            }
            for condition in rule.conditions {
                switch condition {
                case .account(let reference) where !accountIDs.contains(reference.id):
                    throw DomainValidationError.missingReference("rule account")
                case .counterparty(let reference) where !payeeIDs.contains(reference.id):
                    throw DomainValidationError.missingReference("rule payee")
                default: break
                }
            }
        }
    }
}
