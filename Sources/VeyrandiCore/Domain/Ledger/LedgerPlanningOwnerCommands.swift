import Foundation

extension LedgerCommandWorkingRead {
    // swiftlint:disable:next cyclomatic_complexity
    mutating func updatePlanningOwner(_ operation: LedgerCommandOperation, at instant: Date) throws {
        switch operation {
        case .reviewedSubscription(let value):
            try updateSubscription(value.plan, reviewedAt: value.preparedAt, at: instant)
        case .repeatingPayment(let value): try updateRepeatingPayment(value, at: instant)
        case .budget(let value): try updateBudget(value, at: instant)
        case .fundingTarget(let value): try updateFundingTarget(value, at: instant)
        case .goal(let value): try updateGoal(value, at: instant)
        case .receivedCashAssignment(let value): try acceptReceivedCash(value, at: instant)
        case .reviewedFundingUse(let value): try acceptFundingUse(value, at: instant)
        case .reviewedPlanFundingUse(let value): try acceptPlanFundingUse(value, at: instant)
        case .reviewedFundingProposal(let value): try acceptFundingProposal(value, at: instant)
        case .reviewedFundingMove(let value): try acceptFundingMove(value, at: instant)
        case .reviewedGoalRelease(let value): try acceptGoalRelease(value, at: instant)
        default: throw DomainValidationError.invalidValue("planning owner operation")
        }
    }
}

extension LedgerCommandOperation {
    // swiftlint:disable:next cyclomatic_complexity
    func requirePlanningOwnerSpace(_ spaceID: SpaceID) throws {
        switch self {
        case .reviewedSubscription(let value): try value.plan.subscription.metadata.require(spaceID: spaceID)
        case .repeatingPayment(let value): try value.payment.metadata.require(spaceID: spaceID)
        case .budget(let value): try value.budget.metadata.require(spaceID: spaceID)
        case .fundingTarget(let value): try value.metadata.require(spaceID: spaceID)
        case .goal(let value): try value.metadata.require(spaceID: spaceID)
        case .receivedCashAssignment(let value): try value.allocation.metadata.require(spaceID: spaceID)
        case .reviewedFundingUse(let value): try value.use.metadata.require(spaceID: spaceID)
        case .reviewedPlanFundingUse(let value): try value.use.metadata.require(spaceID: spaceID)
        case .reviewedFundingProposal(let value):
            for allocation in value.allocations { try allocation.metadata.require(spaceID: spaceID) }
        case .reviewedFundingMove(let value): try value.use.metadata.require(spaceID: spaceID)
        case .reviewedGoalRelease(let value): try value.use.metadata.require(spaceID: spaceID)
        default: throw DomainValidationError.invalidValue("planning owner operation")
        }
    }
}

extension LedgerBook {
    func planningOwnerChange(
        _ target: LedgerEntityReference, next: LedgerCommandWorkingRead, reason: String?
    ) -> DetailedRevisionChange? {
        let before: LedgerRevisionSnapshot?
        let after: LedgerRevisionSnapshot?
        switch target {
        case .subscription(let ref):
            before = planning.subscriptions.first { $0.subscription.id == ref.id }.map { .subscription($0) }
            after = next.subscriptions.first { $0.subscription.id == ref.id }.map { .subscription($0) }
        case .budget(let ref):
            before = planning.budgets.first { $0.budget.id == ref.id }.map { .budget($0) }
            after = next.budgets.first { $0.budget.id == ref.id }.map { .budget($0) }
        case .fundingTarget(let ref):
            before = planning.targets.first { $0.id == ref.id }.map { .fundingTarget($0) }
            after = next.targets.first { $0.id == ref.id }.map { .fundingTarget($0) }
        case .goal(let ref):
            before = planning.goals.first { $0.id == ref.id }.map { .goal($0) }
            after = next.goals.first { $0.id == ref.id }.map { .goal($0) }
        case .fundingAllocation(let ref):
            before = planning.allocations.first { $0.id == ref.id }.map { .fundingAllocation($0) }
            after = next.allocations.first { $0.id == ref.id }.map { .fundingAllocation($0) }
        default: return nil
        }
        guard let before, let after, before != after else { return nil }
        return .init(before: before, after: after, reason: reason)
    }
}
