import VeyrandiCore

extension NativePlanningDraftContent {
    // swiftlint:disable:next cyclomatic_complexity
    func requireScopedIntent(units: [AccountUnit]) throws {
        switch self {
        case .budget(let input, _, _, _): try input.original?.budget.metadata.require(spaceID: spaceID)
        case .cashBudget(let input, _, _):
            if case .existing(let category) = input.category { try category.metadata.require(spaceID: spaceID) }
        case .goal(let input, _, _, _, _): try input.original?.goal.metadata.require(spaceID: spaceID)
        case .goalAssignment(let input, _): try require(input.source)
        case .cashAssignment(let input, _):
            try input.period.metadata.require(spaceID: spaceID); try require(input.source)
            guard input.budget.plan.periods.contains(input.period) else { throw DomainValidationError.conflict }
        case .cashUse(let input, _): try requireUse(input, units: units)
        case .cashProposal(let input):
            for line in input.lines {
                try line.period.metadata.require(spaceID: spaceID)
                guard line.source.plan.periods.contains(line.period) else { throw DomainValidationError.conflict }
            }
        case .cashMove(let input, _):
            try input.period.metadata.require(spaceID: spaceID); try input.allocation.metadata.require(spaceID: spaceID)
            guard input.budget.plan.periods.contains(input.period), input.allocation.target.id == input.budget.target.id
            else { throw DomainValidationError.conflict }
        }
    }
    private func requireUse(_ input: NativeCashBudgetUseInput, units: [AccountUnit]) throws {
        try input.period.metadata.require(spaceID: spaceID); try input.allocation.metadata.require(spaceID: spaceID)
        guard input.budget.plan.periods.contains(input.period),
            input.allocation.target.id == input.budget.target.id,
            input.allocation.period == input.period.definition.dates
        else { throw DomainValidationError.conflict }
        if case .consumed(let event, let component) = input.choice {
            try event.metadata.require(spaceID: spaceID)
            guard event.components.contains(where: { $0.id == component }),
                event.movements.allSatisfy({ movement in units.contains { $0.id == movement.accountUnit.id } })
            else {
                throw DomainValidationError.missingReference("planning draft actual unit or component")
            }
        }
    }
    private func require(_ source: FundingSource?) throws {
        if case .accountUnit(let reference) = source { try reference.require(spaceID: spaceID) }
    }
}
