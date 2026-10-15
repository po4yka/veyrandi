extension LedgerBook {
    func planningMetadata(for target: LedgerEntityReference) -> RecordMetadata? {
        switch target {
        case .subscription(let ref):
            planning.subscriptions.first { $0.subscription.id == ref.id }?.subscription.metadata
        case .budget(let ref): planning.budgets.first { $0.budget.id == ref.id }?.budget.metadata
        case .fundingTarget(let ref): planning.targets.first { $0.id == ref.id }?.metadata
        case .goal(let ref): planning.goals.first { $0.id == ref.id }?.metadata
        case .fundingAllocation(let ref): planning.allocations.first { $0.id == ref.id }?.metadata
        case .fundingUse(let ref): planning.uses.first { $0.id == ref.id }?.metadata
        default: nil
        }
    }

}
