extension LedgerBook {
    func validateCatalog() throws {
        try Category.validateHierarchy(catalog.categories)
        guard Set(catalog.counterparties.map(\.id)).count == catalog.counterparties.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for category in catalog.categories { try category.metadata.require(spaceID: spaceID) }
        for counterparty in catalog.counterparties { try counterparty.metadata.require(spaceID: spaceID) }
        let categories = Dictionary(uniqueKeysWithValues: catalog.categories.map { ($0.id, $0) })
        let counterparties = Dictionary(uniqueKeysWithValues: catalog.counterparties.map { ($0.id, $0) })
        for event in events { try validateEventCatalog(event, categories: categories, counterparties: counterparties) }
    }

    private func validateEventCatalog(
        _ event: LedgerEvent, categories: [EntityID<Category>: Category],
        counterparties: [EntityID<Counterparty>: Counterparty]
    ) throws {
        for component in event.components {
            if let ref = component.counterparty {
                guard let counterparty = counterparties[ref.id] else {
                    throw DomainValidationError.missingReference("component counterparty")
                }
                if event.metadata.state.hasFinancialEffect, !counterparty.metadata.state.hasFinancialEffect {
                    throw DomainValidationError.invalidState("removed component counterparty")
                }
            }
        }
        for split in event.content.classifications {
            if let ref = split.category {
                guard let category = categories[ref.id] else {
                    throw DomainValidationError.missingReference("classification category")
                }
                if event.metadata.state.hasFinancialEffect, !category.metadata.state.hasFinancialEffect {
                    throw DomainValidationError.invalidState("removed classification category")
                }
                guard let component = event.components.first(where: { $0.id == split.component.id }) else {
                    throw DomainValidationError.missingReference("classification component")
                }
                let incoming = event.movements.contains { $0.component.id == component.id && $0.amount.isPositive }
                guard category.applicability.permits(component.purpose, direction: incoming ? .incoming : .outgoing)
                else { throw DomainValidationError.invalidValue("category applicability") }
            }
        }
    }

    func validateExecution() throws {
        try validateReplayState()
        for entry in trash {
            try entry.group.metadata.require(spaceID: spaceID)
            let priorMembers = Set(entry.priorEvents.flatMap(\.ownedReferences))
            guard priorMembers == entry.group.members,
                Set(entry.priorEvents.map(\.id)).count == entry.priorEvents.count,
                entry.priorEvents.allSatisfy({ $0.metadata.state.hasFinancialEffect })
            else { throw DomainValidationError.invalidState("trash prior effects") }
            for prior in entry.priorEvents { try prior.metadata.require(spaceID: spaceID) }
            guard journal.contains(where: { $0.result.id == entry.group.removalCommand.id }) else {
                throw DomainValidationError.missingReference("trash removal command")
            }
            let current = events.filter { priorMembers.contains(.event(.init(spaceID: spaceID, id: $0.id))) }
            guard Set(current.flatMap(\.ownedReferences)) == priorMembers,
                current.allSatisfy({ $0.metadata.state == .trashed(removedAt: entry.group.removedAt) })
            else { throw DomainValidationError.invalidState("trash current effects") }
        }
        for record in revisions {
            try record.target.requireLedgerSpace(spaceID)
            try record.command.require(spaceID: spaceID)
            guard journal.contains(where: { $0.result.id == record.command.id }) else {
                throw DomainValidationError.missingReference("revision command")
            }
        }
    }

    private func validateReplayState() throws {
        guard generation.rawValue >= UInt64(journal.count) else {
            throw DomainValidationError.invalidState("rewound ledger generation")
        }
        guard Set(journal.map { $0.command.identity.operationID }).count == journal.count,
            Set(journal.map { $0.result.id }).count == journal.count,
            Set(trash.map { $0.group.id }).count == trash.count
        else { throw DomainValidationError.duplicateIdentity }
        for record in journal {
            try record.result.metadata.require(spaceID: spaceID)
            guard record.command.identity == record.result.identity else { throw DomainValidationError.conflict }
            try validateCommandScope(record.command)
        }
    }

    private func validateCommandScope(_ command: LedgerCommand) throws {
        for expected in command.identity.expectedRevisions { try expected.target.requireLedgerSpace(spaceID) }
        for operation in command.operations {
            switch operation {
            case .account(let value): try value.metadata.require(spaceID: spaceID)
            case .unit(let value): try value.metadata.require(spaceID: spaceID)
            case .opening(let value): try value.metadata.require(spaceID: spaceID)
            case .event(let value): try value.metadata.require(spaceID: spaceID)
            case .category(let value): try value.metadata.require(spaceID: spaceID)
            case .counterparty(let value): try value.metadata.require(spaceID: spaceID)
            case .trashEvents, .restore: break
            }
        }
    }
}
