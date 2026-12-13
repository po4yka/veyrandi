extension DomainValidationError {
    public static let incompatibleCategory = invalidValue("category applicability")
}

extension LedgerBook {
    func validateCatalog() throws {
        try Category.validateHierarchy(catalog.categories)
        guard Set(catalog.tags.map(\.id)).count == catalog.tags.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for tag in catalog.tags { try tag.metadata.require(spaceID: spaceID) }
        guard Set(catalog.counterparties.map(\.id)).count == catalog.counterparties.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for category in catalog.categories { try category.metadata.require(spaceID: spaceID) }
        for counterparty in catalog.counterparties { try counterparty.metadata.require(spaceID: spaceID) }
        try validateRules()
        try validateTemplates()
        try validateEventTags()
        try validatePlaces()
        let categories = Dictionary(uniqueKeysWithValues: catalog.categories.map { ($0.id, $0) })
        let counterparties = Dictionary(uniqueKeysWithValues: catalog.counterparties.map { ($0.id, $0) })
        for event in events { try validateEventCatalog(event, categories: categories, counterparties: counterparties) }
    }

    private func validatePlaces() throws {
        let ids = Set(catalog.places.map(\.id))
        guard ids.count == catalog.places.count else { throw DomainValidationError.duplicateIdentity }
        for place in catalog.places { try place.metadata.require(spaceID: spaceID) }
        for event in events {
            if let place = event.content.annotations.place, !ids.contains(place.id) {
                throw DomainValidationError.missingReference("event place")
            }
        }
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
                else { throw DomainValidationError.incompatibleCategory }
            }
        }
    }

    func validateExecution() throws {
        let importedIDs = execution.importedReceipts.map(\.destinationResult.id.rawValue)
        guard execution.purgedEventIDs.isDisjoint(with: events.map(\.id)),
            execution.purgedOperationIDs.isDisjoint(with: journal.map(\.command.identity.operationID)),
            execution.purgedOperationIDs.isDisjoint(with: importedIDs)
        else { throw DomainValidationError.conflict }
        try validateReplayState()
        try validateImportedReceipts()
        let resultIDs = Set(journal.map(\.result.id) + execution.importedReceipts.map(\.destinationResult.id))
        let eventsByID = Dictionary(events.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for entry in trash {
            try entry.group.metadata.require(spaceID: spaceID)
            let priorMembers = entry.group.members
            for prior in entry.priorEvents { try prior.metadata.require(spaceID: spaceID) }
            let removal = entry.group.removalCommand.id
            guard resultIDs.contains(removal) || execution.purgedOperationIDs.contains(removal.rawValue) else {
                throw DomainValidationError.missingReference("trash removal command")
            }
            let current = priorMembers.compactMap { member -> LedgerEvent? in
                if case .event(let reference) = member { return eventsByID[reference.id] }
                return nil
            }
            guard Set(current.flatMap(\.ownedReferences)) == priorMembers,
                current.allSatisfy({ $0.metadata.state == .trashed(removedAt: entry.group.removedAt) })
            else { throw DomainValidationError.invalidState("trash current effects") }
        }
        try validateTrashCoverage()
        for record in revisions {
            try record.target.requireLedgerSpace(spaceID)
            try record.command.require(spaceID: spaceID)
            guard resultIDs.contains(record.command.id) else {
                throw DomainValidationError.missingReference("revision command")
            }
        }
        try validateRevisionRecords()
    }

    private func validateImportedReceipts() throws {
        let imported = execution.importedReceipts
        let resultIDs = journal.map(\.result.id) + imported.map(\.destinationResult.id)
        guard Set(resultIDs).count == resultIDs.count,
            Set(
                imported.map {
                    ImportedReceiptOrigin(spaceID: $0.source.result.metadata.spaceID, resultID: $0.source.result.id)
                }
            ).count
                == imported.count
        else { throw DomainValidationError.duplicateIdentity }
        for receipt in imported { try receipt.destinationResult.require(spaceID: spaceID) }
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
            try validateCommandScope(record.command)
            try validateCommitted(record)
        }
    }

    func validateCommandScope(_ command: LedgerCommand) throws {
        for expected in command.identity.expectedRevisions { try expected.target.requireLedgerSpace(spaceID) }
        for operation in command.operations {
            switch operation {
            case .account(let value): try value.metadata.require(spaceID: spaceID)
            case .unit(let value): try value.metadata.require(spaceID: spaceID)
            case .opening(let value): try value.metadata.require(spaceID: spaceID)
            case .reconciliation(let value): try value.metadata.require(spaceID: spaceID)
            case .event(let value): try value.metadata.require(spaceID: spaceID)
            case .category, .tag, .place, .rule, .template, .counterparty: try operation.requireCatalogSpace(spaceID)
            case .reviewedInvestmentOpening, .reviewedInvestmentTrade, .reviewedInvestmentReversal,
                .reviewedInvestmentAction, .reviewedInvestmentActionReversal, .noncashPosition, .capitalSnapshot,
                .investmentAsset,
                .investmentHolding,
                .reviewedDebtSettlement, .reviewedDebtSettlementChange, .debt,
                .reviewedSubscription, .repeatingPayment, .budget, .fundingTarget, .goal,
                .receivedCashAssignment,
                .reviewedFundingUse, .reviewedPlanFundingUse, .reviewedFundingProposal, .reviewedFundingMove,
                .reviewedGoalRelease:
                try operation.requireFinancialOwnerSpace(spaceID)
            case .trashEvents, .restore, .reorderCategories, .reorderAccounts: break
            }
        }
    }
}

private struct ImportedReceiptOrigin: Hashable {
    let spaceID: SpaceID
    let resultID: EntityID<CommandResult>
}
