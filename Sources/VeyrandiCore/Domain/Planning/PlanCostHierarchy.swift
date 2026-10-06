extension PlanCostEngine {
    static func planScope(root: PlannedSpending, descendants: [PlannedSpending]) throws -> Set<
        EntityID<PlannedSpending>
    > {
        try PlanningValidation.unique([root.id] + descendants.map(\.id))
        let plans = Dictionary(uniqueKeysWithValues: ([root] + descendants).map { ($0.id, $0) })
        if let parent = root.definition.parent, plans[parent.id] != nil {
            throw DomainValidationError.invalidValue("plan hierarchy cycle")
        }
        for plan in descendants {
            try plan.metadata.require(spaceID: root.metadata.spaceID)
            var current = plan
            var seen: Set<EntityID<PlannedSpending>> = []
            while current.id != root.id {
                guard seen.insert(current.id).inserted else {
                    throw DomainValidationError.invalidValue("plan hierarchy cycle")
                }
                guard let parent = current.definition.parent, let next = plans[parent.id] else {
                    throw DomainValidationError.missingReference("plan hierarchy parent")
                }
                current = next
            }
        }
        return Set(plans.keys)
    }
    static func owners(_ input: PlanCostInput) -> [EntityID<CostComponent>: EntityID<PlannedSpending>] {
        let variants = Dictionary(uniqueKeysWithValues: input.variants.map { ($0.id, $0.plan.id) })
        return Dictionary(
            uniqueKeysWithValues: input.components.compactMap { cost in
                variants[cost.variant.id].map { (cost.id, $0) }
            })
    }
    static func statuses(_ input: PlanCostInput) -> [EntityID<PlannedSpending>: PlanStatus] {
        Dictionary(
            uniqueKeysWithValues: ([input.plan] + input.descendants).map {
                ($0.id, $0.metadata.state.hasFinancialEffect ? $0.definition.status : .cancelled)
            })
    }
}
