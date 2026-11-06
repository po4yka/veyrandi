import Foundation
import VeyrandiCore

/// Reads a stored plan as the Core plan records, so one set of engines computes every plan figure.
enum NativePlanProjection {
    static func evaluate(
        _ plan: NativePlan, option: EntityID<PlanVariant>?, context: FinancialCalculationContext,
        read: FinancialEngineRead, horizon: FinancialDateRange? = nil
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        var input = try input(plan, option: option, spaceID: read.ledger.spaceID)
        input.horizon = horizon
        return try PlanCostEngine.evaluate(input, context: context, current: read.basis)
    }

    private static func metadata(_ plan: NativePlan, spaceID: SpaceID) throws -> RecordMetadata {
        try RecordMetadata(spaceID: spaceID, createdAt: plan.createdAt)
    }

    static func input(_ plan: NativePlan, option: EntityID<PlanVariant>?, spaceID: SpaceID) throws -> PlanCostInput {
        let metadata = try metadata(plan, spaceID: spaceID)
        let core = try PlannedSpending(
            id: .init(plan.id), metadata: metadata,
            definition: .init(name: plan.name, kind: plan.kind, status: status(plan.status)))
        let reference = ScopedReference<PlannedSpending>(spaceID: spaceID, id: core.id)
        let base = try PlanVariant(id: .init(plan.id), metadata: metadata, plan: reference, name: plan.name)
        let chosen = plan.options.first { $0.id == option }
        let variants =
            try [base]
            + plan.options.map {
                try PlanVariant(
                    id: $0.id, metadata: metadata, plan: reference, name: $0.name, exclusiveGroup: .init(plan.id))
            }
        var components = try costs(plan.costs, variant: base.id, plan: plan, metadata: metadata)
        if let chosen {
            components += try costs(chosen.costs, variant: chosen.id, plan: plan, metadata: metadata)
        }
        components += try deposits(plan, variant: base.id, metadata: metadata)
        if plan.costs.isEmpty, chosen == nil {
            let pricing = try CostPricing(estimate: EstimateRange(target: plan.estimate))
            components.append(
                try CostComponent(
                    id: plan.statedCost, metadata: metadata, variant: .init(spaceID: spaceID, id: base.id),
                    definition: .init(name: plan.name, kind: .item, pricing: pricing)))
        }
        return PlanCostInput(
            plan: core, variants: variants, selected: Set([base.id] + (chosen.map { [$0.id] } ?? [])),
            components: components)
    }

    private static func status(_ value: NativePlanStatus) -> PlanStatus {
        switch value {
        case .draft, .onHold: .intended
        case .active: .active
        case .completed: .completed
        case .cancelled: .cancelled
        }
    }

    /// A monthly or yearly cost counts over the horizon of the plan: quantity times its payments in that time.
    static func occurrences(_ frequency: NativePlanCostFrequency, months: Int) -> Int {
        switch frequency {
        case .once: 1
        case .monthly: months
        case .yearly: (months + 11) / 12
        }
    }

    private static func costs(
        _ values: [NativePlanCost], variant: EntityID<PlanVariant>, plan: NativePlan, metadata: RecordMetadata
    ) throws -> [CostComponent] {
        let spaceID = metadata.spaceID
        let parent = values.first { !$0.includedInPrice }?.id
        return try values.map { cost in
            let count = Int64(cost.quantity * occurrences(cost.frequency, months: plan.horizonMonths))
            let pricing: CostPricing
            if let price = cost.price {
                pricing = try CostPricing(
                    quantity: ExactDecimal(integer: count), unitPrice: price, estimate: EstimateRange(),
                    includedInParent: cost.includedInPrice)
            } else {
                pricing = try CostPricing(estimate: EstimateRange(), includedInParent: cost.includedInPrice)
            }
            let kind: CostKind = cost.frequency == .once ? cost.kind : .runningCost
            return try CostComponent(
                id: cost.id, metadata: metadata, variant: .init(spaceID: spaceID, id: variant),
                definition: .init(
                    name: cost.name, kind: kind, required: cost.required,
                    parent: cost.includedInPrice ? parent.map { .init(spaceID: spaceID, id: $0) } : nil,
                    pricing: pricing))
        }
    }

    private static func deposits(
        _ plan: NativePlan, variant: EntityID<PlanVariant>, metadata: RecordMetadata
    ) throws -> [CostComponent] {
        try plan.stages.filter(\.refundable).map { stage in
            try CostComponent(
                id: stage.depositCost, metadata: metadata, variant: .init(spaceID: metadata.spaceID, id: variant),
                definition: .init(
                    name: stage.name, kind: .deposit,
                    pricing: .init(estimate: EstimateRange(target: stage.amount))))
        }
    }

    /// The links of a plan. A return or a retained deposit is not a payment, so it is not a Core payment link.
    static func actualRecords(_ plan: NativePlan, spaceID: SpaceID) throws -> PlanActualRecords {
        let metadata = try metadata(plan, spaceID: spaceID)
        let deposits = Dictionary(
            uniqueKeysWithValues: plan.stages.filter(\.refundable).map { ($0.id, $0.depositCost) })
        let fallback = plan.selectedCosts.first { !$0.includedInPrice }?.id ?? plan.statedCost
        var records = PlanActualRecords()
        records.costs = try input(plan, option: plan.selectedOption, spaceID: spaceID).components
        records.links = try plan.payments.filter { $0.role == .payment }.map { payment in
            try PlanActualLink(
                id: payment.id, metadata: metadata,
                cost: .init(spaceID: spaceID, id: payment.stage.flatMap { deposits[$0] } ?? fallback),
                actual: .init(spaceID: spaceID, id: payment.component), share: payment.amount)
        }
        return records
    }
}
