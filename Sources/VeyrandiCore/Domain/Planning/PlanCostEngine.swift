public struct ExactEstimateRange: Hashable, Sendable {
    public let low: ExactQuantity?
    public let target: ExactQuantity?
    public let high: ExactQuantity?
    public init(low: ExactQuantity? = nil, target: ExactQuantity? = nil, high: ExactQuantity? = nil) {
        self.low = low
        self.target = target
        self.high = high
    }
}
public struct PlanTaxBasis: Hashable, Sendable {
    public let rate: ExactDecimal
    public let components: Set<EntityID<CostComponent>>
    public let included: Bool
    public init(rate: ExactDecimal, components: Set<EntityID<CostComponent>>, included: Bool = false) throws {
        guard !rate.isNegative, !components.isEmpty else { throw DomainValidationError.invalidValue("plan tax basis") }
        self.rate = rate
        self.components = components
        self.included = included
    }
}
public struct PlanCostInput: Hashable, Sendable {
    public let plan: PlannedSpending
    public let variants: [PlanVariant]
    public let selected: Set<EntityID<PlanVariant>>
    public let components: [CostComponent]
    public let tax: [EntityID<CostComponent>: PlanTaxBasis]
    public var descendants: [PlannedSpending] = []
    /// The period the estimate describes. A comparison needs both sides to name the same period.
    public var horizon: FinancialDateRange?
    /// Quotes for estimate-priced components. The latest observation up to the cutoff day prices a component.
    public var revisions: [EstimateRevision] = []
    public init(
        plan: PlannedSpending, variants: [PlanVariant], selected: Set<EntityID<PlanVariant>>,
        components: [CostComponent], tax: [EntityID<CostComponent>: PlanTaxBasis] = [:]
    ) {
        self.plan = plan
        self.variants = variants
        self.selected = selected
        self.components = components
        self.tax = tax
    }
}
public struct PlanCostCalculation: Hashable, Sendable {
    public let plan: EntityID<PlannedSpending>
    public let status: PlanStatus
    public let plans: [EntityID<PlannedSpending>: PlanStatus]
    public let owners: [EntityID<CostComponent>: EntityID<PlannedSpending>]
    public let intentCash: ExactEstimateRange
    public let intentComponents: Set<EntityID<CostComponent>>
    public let selected: Set<EntityID<PlanVariant>>
    public let cash: ExactEstimateRange
    public let consumed: ExactEstimateRange
    public let refundable: ExactEstimateRange
    public let components: [EntityID<CostComponent>: ExactEstimateRange]
    public let kinds: [EntityID<CostComponent>: CostKind]
    public let additive: Set<EntityID<CostComponent>>
    public let horizon: FinancialDateRange?
    /// The cost kind of each gap that names one cost, by gap text.
    public let gapKinds: [String: CostKind]
}
public enum PlanCostEngine {
    public static func evaluate(
        _ input: PlanCostInput, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        try context.requireCurrent(current)
        try validate(input, context: context)
        let context = try context.capturing(
            [FinancialInputCapture.record(input.plan.id, metadata: input.plan.metadata)]
                + input.descendants.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.variants.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.components.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.revisions.map(capture))
        guard input.plan.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "plan-cost-v1", value: nil, gaps: ["inactive plan"])
        }
        // Only an effective plan needs live selections; a trashed plan returns above.
        guard input.variants.allSatisfy({ !input.selected.contains($0.id) || $0.metadata.state.hasFinancialEffect })
        else { throw DomainValidationError.invalidState("selected variant") }
        guard !input.selected.isEmpty else {
            return try FinancialCalculationResult(
                context: context, formula: "plan-cost-v1", value: nil, gaps: ["no selected variant"])
        }
        var state = PlanCostState(context: context)
        state.horizon = input.horizon
        let activePlans = Set(([input.plan] + input.descendants).filter(\.metadata.state.hasFinancialEffect).map(\.id))
        let owners = owners(input)
        let selected = input.components.filter {
            input.selected.contains($0.variant.id) && $0.metadata.state.hasFinancialEffect
                && owners[$0.id].map(activePlans.contains) == true
        }
        let available = available(selected)
        let quotes = quotes(input, cutoff: context.cutoff)
        for cost in selected where cost.definition.kind != .tax || input.tax[cost.id] == nil {
            try state.include(cost, available: available, quote: quotes[cost.id])
        }
        try resolveTaxes(input, selected: selected, state: &state)
        let value = try state.result(
            plan: input.plan.id, status: input.plan.definition.status, selected: input.selected,
            owners: owners, statuses: statuses(input))
        return try FinancialCalculationResult(context: context, formula: "plan-cost-v1", value: value, gaps: state.gaps)
    }
    /// The selected costs whose included-in-parent links all lead to selected costs. The hierarchy is validated.
    static func available(_ selected: [CostComponent]) -> Set<EntityID<CostComponent>> {
        let costs = Dictionary(uniqueKeysWithValues: selected.map { ($0.id, $0) })
        return Set(
            selected.filter { cost in
                var current = cost
                while current.definition.pricing.includedInParent {
                    guard let parent = current.definition.parent, let next = costs[parent.id] else { return false }
                    current = next
                }
                return true
            }.map(\.id))
    }
    static func resolveTaxes(_ input: PlanCostInput, selected: [CostComponent], state: inout PlanCostState) throws {
        let costs = Dictionary(uniqueKeysWithValues: selected.filter { input.tax[$0.id] != nil }.map { ($0.id, $0) })
        let selectedIDs = Set(selected.map(\.id))
        var unresolved: [EntityID<CostComponent>: Int] = [:]
        var dependents: [EntityID<CostComponent>: [EntityID<CostComponent>]] = [:]
        var ready: [EntityID<CostComponent>] = []
        var edges = 0
        for id in costs.keys {
            guard let tax = input.tax[id] else { throw DomainValidationError.missingReference("tax base") }
            // A base that is not a tax of this evaluation is final: it is known, or it is unavailable.
            let dependencies = tax.components.intersection(costs.keys)
            edges += dependencies.count
            guard edges <= 100000 else { throw DomainValidationError.outOfRange("tax dependency size") }
            unresolved[id] = dependencies.count
            if dependencies.isEmpty { ready.append(id) }
            for dependency in dependencies { dependents[dependency, default: []].append(id) }
        }
        var index = 0
        while index < ready.count {
            let id = ready[index]
            index += 1
            guard let cost = costs[id], let tax = input.tax[id] else {
                throw DomainValidationError.missingReference("tax component")
            }
            try state.includeTax(cost, basis: tax, selected: selectedIDs)
            for dependent in dependents[id] ?? [] {
                unresolved[dependent, default: 0] -= 1
                if unresolved[dependent] == 0 { ready.append(dependent) }
            }
        }
        guard index == costs.count else { throw DomainValidationError.invalidValue("tax dependency cycle") }
    }
    static func validate(_ input: PlanCostInput, context: FinancialCalculationContext) throws {
        try input.plan.metadata.require(spaceID: context.basis.spaceID)
        guard input.components.count <= 10000, input.variants.count <= 10000 else {
            throw DomainValidationError.outOfRange("plan calculation size")
        }
        try PlanningValidation.unique(input.variants.map(\.id))
        try CostComponent.validateHierarchy(input.components)
        try validateRevisions(input, spaceID: context.basis.spaceID)
        let componentIDs = Set(input.components.map(\.id))
        guard Set(input.tax.keys).isSubset(of: componentIDs) else {
            throw DomainValidationError.missingReference("plan tax component")
        }
        guard input.tax.values.allSatisfy({ $0.components.isSubset(of: componentIDs) }) else {
            throw DomainValidationError.missingReference("tax base")
        }
        let planIDs = try planScope(root: input.plan, descendants: input.descendants)
        let variantIDs = Set(input.variants.map(\.id))
        guard input.selected.isSubset(of: variantIDs) else {
            throw DomainValidationError.missingReference("selected variant")
        }
        var groups: Set<EntityID<PlanVariantGroup>> = []
        for variant in input.variants {
            try variant.metadata.require(spaceID: context.basis.spaceID)
            guard planIDs.contains(variant.plan.id) else {
                throw DomainValidationError.missingReference("variant plan")
            }
            if input.selected.contains(variant.id) {
                if let group = variant.exclusiveGroup, !groups.insert(group).inserted {
                    throw DomainValidationError.invalidValue("exclusive variants")
                }
            }
        }
        for component in input.components {
            try component.metadata.require(spaceID: context.basis.spaceID)
            guard variantIDs.contains(component.variant.id) else {
                throw DomainValidationError.missingReference("cost variant")
            }
        }
    }
}
