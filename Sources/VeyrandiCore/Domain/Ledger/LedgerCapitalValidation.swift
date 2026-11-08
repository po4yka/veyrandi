extension LedgerBook {
    func validateCapital() throws {
        try validateInvestments()
        guard capital.noncash.count <= 4096 else { throw DomainValidationError.outOfRange("noncash positions") }
        try PlanningValidation.unique(capital.noncash.map(\.id))
        for value in capital.noncash { try value.metadata.require(spaceID: spaceID) }
        guard capital.snapshots.count <= 4096 else { throw DomainValidationError.outOfRange("capital snapshots") }
        try PlanningValidation.unique(capital.snapshots.map(\.id))
        for value in capital.snapshots { try value.metadata.require(spaceID: spaceID) }
        guard capital.debts.count <= 4096 else { throw DomainValidationError.outOfRange("debt portfolio") }
        try PlanningValidation.unique(capital.debts.map { $0.debt.id })
        try PlanningValidation.unique(capital.debts.flatMap { $0.terms.map(\.id) })
        let inputs = try capital.debts.map { plan in
            try plan.debt.metadata.require(spaceID: spaceID)
            if let unit = plan.debt.definition.liabilityAccount {
                guard units.contains(where: { $0.id == unit.id }) else {
                    throw DomainValidationError.missingReference("debt liability unit")
                }
            }
            if let target = plan.debt.definition.repaymentTarget {
                guard planning.targets.contains(where: { $0.id == target.id }) else {
                    throw DomainValidationError.missingReference("debt repayment target")
                }
            }
            let input = try plan.calculation(events: events)
            try DebtCalculationValidation.validateScope(input, space: spaceID)
            if plan.debt.metadata.state.hasFinancialEffect { try DebtCalculationValidation.validateRecords(input) }
            return input
        }
        try DebtPortfolioValidation.validateActualCaps(inputs)
    }
}

extension LedgerCommandOperation {
    func requireFinancialOwnerSpace(_ spaceID: SpaceID) throws {
        if case .reviewedInvestmentOpening(let value) = self {
            try value.source.position.metadata.require(spaceID: spaceID)
        } else if case .reviewedInvestmentTrade(let value) = self {
            try value.source.position.metadata.require(spaceID: spaceID)
            try value.event.metadata.require(spaceID: spaceID)
        } else if let position = reversedPosition {
            try position.metadata.require(spaceID: spaceID)
        } else if case .reviewedInvestmentAction(let value) = self {
            try value.source.position.metadata.require(spaceID: spaceID)
            try value.asset.asset.metadata.require(spaceID: spaceID)
        } else if case .investmentAsset(let value) = self {
            try value.asset.metadata.require(spaceID: spaceID)
        } else if case .noncashPosition(let value) = self {
            try value.metadata.require(spaceID: spaceID)
        } else if case .investmentHolding(let value) = self {
            try value.position.metadata.require(spaceID: spaceID)
        } else if case .debt(let value) = self {
            try value.debt.metadata.require(spaceID: spaceID)
        } else if case .reviewedDebtSettlement(let value) = self {
            try value.source.debt.metadata.require(spaceID: spaceID)
            try value.event.metadata.require(spaceID: spaceID)
        } else if case .reviewedDebtSettlementChange(let value) = self {
            try value.source.debt.metadata.require(spaceID: spaceID)
        } else {
            try requireRecordOwnerSpace(spaceID)
        }
    }

    /// A retained Capital snapshot, or a planning owner.
    private func requireRecordOwnerSpace(_ spaceID: SpaceID) throws {
        if case .capitalSnapshot(let value) = self {
            try value.metadata.require(spaceID: spaceID)
        } else {
            try requirePlanningOwnerSpace(spaceID)
        }
    }

    /// The holding of a reviewed trade or corporate action reversal.
    private var reversedPosition: AssetPosition? {
        switch self {
        case .reviewedInvestmentReversal(let value): value.source.position
        case .reviewedInvestmentActionReversal(let value): value.source.position
        default: nil
        }
    }
}

extension LedgerBook {
    func requireDebtRepaymentAlone(_ command: LedgerCommand) throws {
        if command.operations.contains(where: { if case .reviewedDebtSettlement = $0 { true } else { false } }) {
            guard command.operations.count == 1 else {
                throw DomainValidationError.invalidValue("debt repayment requires separate review")
            }
        }
    }
}

extension LedgerBook {
    func requireInvestmentTradeAlone(_ command: LedgerCommand) throws {
        if command.operations.contains(where: { if case .reviewedInvestmentTrade = $0 { true } else { false } }) {
            guard command.operations.count == 1 else {
                throw DomainValidationError.invalidValue("investment trade requires separate review")
            }
        }
    }
}

extension LedgerBook {
    func requireInvestmentOpeningAlone(_ command: LedgerCommand) throws {
        if command.operations.contains(where: { if case .reviewedInvestmentOpening = $0 { true } else { false } }) {
            guard command.operations.count == 1 else {
                throw DomainValidationError.invalidValue("investment opening requires separate review")
            }
        }
    }
}
