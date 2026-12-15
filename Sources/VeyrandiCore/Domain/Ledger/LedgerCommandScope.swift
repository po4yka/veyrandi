struct LedgerCommandScope {
    let spaceID: SpaceID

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

    func validateCommitted(_ record: LedgerCommandRecord) throws {
        guard case .committed(let committed) = record.result.outcome else {
            throw DomainValidationError.invalidState("command outcome")
        }
        guard explicitTargets(of: record.command).isSubset(of: committed) else {
            throw DomainValidationError.invalidState("command result targets")
        }
    }

    private func explicitTargets(of command: LedgerCommand) -> Set<LedgerEntityReference> {
        var targets = Set(command.operations.compactMap(\.directTarget))
        for operation in command.operations {
            switch operation {
            case .reconciliation(let record):
                if let event = record.adjustment { targets.insert(.event(event)) }
            case .trashEvents(let ids, let snapshots):
                for id in snapshots { targets.insert(.capitalSnapshot(.init(spaceID: spaceID, id: id))) }
                for id in ids { targets.insert(.event(.init(spaceID: spaceID, id: id))) }
            default: break
            }
        }
        return targets
    }
}
