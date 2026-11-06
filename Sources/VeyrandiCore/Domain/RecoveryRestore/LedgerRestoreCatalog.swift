extension LedgerRestoreMapper {
    func tag(_ value: Tag) throws -> Tag {
        try .init(id: id(value.id), metadata: metadata(value.metadata), name: value.name)
    }

    func place(_ value: Place) throws -> Place {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), name: value.name, location: value.location,
            address: value.address)
    }

    func tagLink(_ value: TagLink) throws -> TagLink {
        let target: ClassificationTarget
        switch value.target {
        case .event(let value): target = .event(try reference(value))
        case .component(let value): target = .component(try reference(value))
        case .split(let value): target = .split(try reference(value))
        }
        return try .init(target: target, tag: reference(value.tag))
    }

    func rule(_ value: ClassificationRule) throws -> ClassificationRule {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), rank: value.rank,
            conditions: value.conditions.map(ruleCondition),
            action: .init(
                category: value.action.category.map(reference), tags: Set(value.action.tags.map(reference)),
                excludedFromReports: value.action.excludedFromReports,
                accountUnit: value.action.accountUnit.map(reference)))
    }

    private func ruleCondition(_ value: RuleCondition) throws -> RuleCondition {
        switch value {
        case .account(let value): .account(try reference(value))
        case .counterparty(let value): .counterparty(try reference(value))
        case .currency, .purpose, .textContains: value
        }
    }
}
