public struct ComponentFulfilment: DomainEntity, Hashable, Sendable {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let component: ScopedReference<CostComponent>
    public let status: MilestoneStatus
    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        component: ScopedReference<CostComponent>, status: MilestoneStatus
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.component = component
        self.status = status
    }
}
public struct PlanCompletionRecords: Hashable, Sendable {
    public var descendants: [PlannedSpending] = []
    public var variants: [PlanVariant] = []
    public var costs: [CostComponent] = []
    public var fulfilment: [ComponentFulfilment] = []
    public var stages: [PaymentStage] = []
    public var obligations: [ObligationCalendarItem] = []
    public var optionalStages: Set<EntityID<PaymentStage>> = []
    public var milestones: [Milestone] = []
    public var requiredMilestones: Set<EntityID<Milestone>> = []
    public init() {}
}
public struct PlanCompletionInput: Hashable, Sendable {
    public let plan: PlannedSpending
    public let records: PlanCompletionRecords
    public init(plan: PlannedSpending, records: PlanCompletionRecords) {
        self.plan = plan
        self.records = records
    }
}
public struct PlanCompletionCalculation: Hashable, Sendable {
    public let canComplete: Bool
    public let missingFulfilment: Set<EntityID<CostComponent>>
    public let unsettledStages: Set<EntityID<PaymentStage>>
    public let cancelled: Bool
    public let missingMilestones: Set<EntityID<Milestone>>
}
public enum PlanCompletionEngine {
    public static func evaluate(
        _ input: PlanCompletionInput, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<PlanCompletionCalculation> {
        try context.requireCurrent(current)
        try input.plan.metadata.require(spaceID: current.spaceID)
        let records = input.records
        guard
            [
                records.descendants.count, records.variants.count, records.costs.count, records.fulfilment.count,
                records.stages.count, records.obligations.count, records.milestones.count,
            ].allSatisfy({ $0 <= 10000 })
        else { throw DomainValidationError.outOfRange("plan calculation size") }
        try PlanningValidation.unique(input.records.costs.map(\.id))
        try PlanningValidation.unique(input.records.stages.map(\.id))
        try PlanningValidation.unique(input.records.obligations.map(\.obligation))
        try validate(input, space: current.spaceID)
        guard input.plan.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context.capturing([PlanningEngineCapture.record(input.plan.id, input.plan.metadata)]),
                formula: "plan-completion-v1", value: nil, gaps: ["trashed plan"])
        }
        let context = try context.capturing(
            [PlanningEngineCapture.record(input.plan.id, input.plan.metadata)]
                + input.records.descendants.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.variants.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.costs.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.stages.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.fulfilment.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.milestones.map { PlanningEngineCapture.record($0.id, $0.metadata) })
        let missing = missingCosts(input)
        let unsettled = unsettledStages(input)
        let cancelled = input.plan.definition.status == .cancelled
        let missingMilestones = Set(
            input.records.milestones.filter {
                input.records.requiredMilestones.contains($0.id) && $0.status != .fulfilled && $0.status != .waived
            }.map(\.id))
        return try FinancialCalculationResult(
            context: context, formula: "plan-completion-v1",
            value: PlanCompletionCalculation(
                canComplete: missing.isEmpty && unsettled.isEmpty && missingMilestones.isEmpty && !cancelled,
                missingFulfilment: missing, unsettledStages: unsettled, cancelled: cancelled,
                missingMilestones: missingMilestones))
    }
}
extension PlanCompletionEngine {
    static func missingCosts(_ input: PlanCompletionInput) -> Set<EntityID<CostComponent>> {
        let plans = Dictionary(uniqueKeysWithValues: ([input.plan] + input.records.descendants).map { ($0.id, $0) })
        let owners = Dictionary(uniqueKeysWithValues: input.records.variants.map { ($0.id, $0.plan.id) })
        let fulfilment = Dictionary(
            uniqueKeysWithValues: input.records.fulfilment.filter { $0.metadata.state.hasFinancialEffect }.map {
                ($0.component.id, $0.status)
            })
        var missing: Set<EntityID<CostComponent>> = []
        for cost in input.records.costs where cost.definition.required && cost.metadata.state.hasFinancialEffect {
            guard let owner = owners[cost.variant.id], let plan = plans[owner],
                plan.metadata.state.hasFinancialEffect, plan.definition.status != .cancelled
            else { continue }
            let state = fulfilment[cost.id]
            if state != .fulfilled && state != .waived { missing.insert(cost.id) }
        }
        return missing
    }
    static func unsettledStages(_ input: PlanCompletionInput) -> Set<EntityID<PaymentStage>> {
        let costs = Dictionary(uniqueKeysWithValues: input.records.costs.map { ($0.id, $0) })
        let statuses = Dictionary(uniqueKeysWithValues: input.records.obligations.map { ($0.obligation, $0) })
        var unsettled: Set<EntityID<PaymentStage>> = []
        for stage in input.records.stages where stage.metadata.state.hasFinancialEffect {
            guard costs[stage.component.id]?.definition.required == true,
                !input.records.optionalStages.contains(stage.id)
            else { continue }
            guard let item = statuses[stage.obligation], [.paid, .waived, .settled].contains(item.status),
                item.cancelled.amount.isZero, item.remaining.amount.isZero
            else {
                unsettled.insert(stage.id)
                continue
            }
        }
        return unsettled
    }

    static func validateFulfilment(
        _ records: PlanCompletionRecords, space: SpaceID, costs: Set<EntityID<CostComponent>>
    ) throws {
        let effectiveCosts = Set(records.costs.filter { $0.metadata.state.hasFinancialEffect }.map(\.id))
        for stage in records.stages where stage.metadata.state.hasFinancialEffect {
            try stage.metadata.require(spaceID: space)
            guard effectiveCosts.contains(stage.component.id) else {
                throw DomainValidationError.missingReference("active stage cost")
            }
        }
        for fulfilment in records.fulfilment {
            try fulfilment.metadata.require(spaceID: space)
            guard costs.contains(fulfilment.component.id),
                !fulfilment.metadata.state.hasFinancialEffect || effectiveCosts.contains(fulfilment.component.id)
            else {
                throw DomainValidationError.missingReference("fulfilment cost")
            }
        }
    }
    static func validate(_ input: PlanCompletionInput, space: SpaceID) throws {
        let records = input.records
        try PlanningValidation.unique(records.variants.map(\.id))
        try PlanningValidation.unique(records.fulfilment.map(\.id))
        try PlanningValidation.unique(
            records.fulfilment.filter { $0.metadata.state.hasFinancialEffect }.map(\.component))
        try PlanningValidation.unique(records.milestones.map(\.id))
        let plans = try PlanCostEngine.planScope(root: input.plan, descendants: records.descendants)
        let variants = Set(records.variants.map(\.id))
        let costs = Set(records.costs.map(\.id))
        guard records.optionalStages.isSubset(of: Set(records.stages.map(\.id))),
            records.requiredMilestones.isSubset(of: Set(records.milestones.map(\.id)))
        else {
            throw DomainValidationError.missingReference("completion requirement")
        }
        for variant in records.variants {
            try variant.metadata.require(spaceID: space)
            guard plans.contains(variant.plan.id) else { throw DomainValidationError.invalidValue("completion plan") }
        }
        for cost in records.costs {
            try cost.metadata.require(spaceID: space)
            guard variants.contains(cost.variant.id) else {
                throw DomainValidationError.missingReference("completion variant")
            }
        }
        try validateFulfilment(records, space: space, costs: costs)
        for item in records.obligations { try item.obligation.require(spaceID: space) }
        for milestone in records.milestones {
            try milestone.metadata.require(spaceID: space)
            guard plans.contains(milestone.plan.id) else { throw DomainValidationError.invalidValue("milestone plan") }
        }
    }
}
public struct PlanComparisonBasis: Hashable, Sendable {
    public let horizon: FinancialDateRange
    public let includedCosts: Set<CostKind>
    public init(horizon: FinancialDateRange, includedCosts: Set<CostKind>) {
        self.horizon = horizon
        self.includedCosts = includedCosts
    }
}
public enum PlanComparisonEngine {
    public static func compare(
        _ left: FinancialCalculationResult<PlanCostCalculation>,
        _ right: FinancialCalculationResult<PlanCostCalculation>, bases: [PlanComparisonBasis],
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<ExactEstimateRange> {
        try left.requireCurrent(current)
        try right.requireCurrent(current)
        let context = try PlanningEngineCapture.merge(left.context, right.context)
        guard bases.count == 2, bases[0] == bases[1] else {
            throw DomainValidationError.invalidValue("incompatible plan comparison")
        }
        guard let first = left.value, let second = right.value else {
            return try FinancialCalculationResult(
                context: context, formula: "plan-comparison-v1", value: nil,
                gaps: left.gaps + right.gaps + ["missing comparison cost"])
        }
        let firstRange = try selected(first, included: bases[0].includedCosts, context: context)
        let secondRange = try selected(second, included: bases[1].includedCosts, context: context)
        let result = try ExactEstimateRange(
            low: difference(firstRange.low, secondRange.high),
            target: difference(firstRange.target, secondRange.target),
            high: difference(firstRange.high, secondRange.low))
        return try FinancialCalculationResult(
            context: context, formula: "plan-comparison-v1", value: result,
            gaps: left.gaps + right.gaps)
    }
    static func selected(
        _ value: PlanCostCalculation, included: Set<CostKind>,
        context: FinancialCalculationContext
    ) throws -> ExactEstimateRange {
        let ranges = value.components.filter {
            value.additive.contains($0.key) && value.kinds[$0.key].map { included.contains($0) } == true
        }.map(\.value)
        return try PlanCostState(context: context).total(ranges)
    }
    static func difference(_ left: ExactQuantity?, _ right: ExactQuantity?) throws -> ExactQuantity? {
        guard let left, let right else { return nil }
        return try left.subtracting(right)
    }
}
