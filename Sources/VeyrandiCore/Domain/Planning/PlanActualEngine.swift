import Foundation

/// An obligation record together with its calendar item. The obligation owner names the plan of the commitment.
public struct PlanCommitment: Hashable, Sendable {
    public let obligation: Obligation
    public let item: ObligationCalendarItem
    public init(obligation: Obligation, item: ObligationCalendarItem) throws {
        guard item.obligation == ScopedReference(spaceID: obligation.metadata.spaceID, id: obligation.id) else {
            throw DomainValidationError.missingReference("commitment obligation")
        }
        self.obligation = obligation
        self.item = item
    }
}
public struct PlanActualRecords: Hashable, Sendable {
    public var costs: [CostComponent] = []
    public var links: [PlanActualLink] = []
    public var exposures: [DepositExposure] = []
    public var depositSettlements: [PlanDepositSettlement] = []
    public var commitments: [PlanCommitment] = []
    public init() {}
}
public struct PlanActualInput: Hashable, Sendable {
    public let estimate: FinancialCalculationResult<PlanCostCalculation>
    public let ledger: LedgerBook
    public let records: PlanActualRecords
    public init(
        estimate: FinancialCalculationResult<PlanCostCalculation>, ledger: LedgerBook,
        records: PlanActualRecords
    ) {
        self.estimate = estimate
        self.ledger = ledger
        self.records = records
    }
}
public struct PlanActualCalculation: Hashable, Sendable {
    public let grossPaid: ExactQuantity
    public let refunded: ExactQuantity
    public let netCashPaid: ExactQuantity
    public let consumed: ExactQuantity
    public let refundableExposure: ExactQuantity
    public let disputed: ExactQuantity
    public let variance: ExactQuantity?
    public let unpaidCash: ExactQuantity?
    public let payableCommitments: ExactQuantity
    public let survivingCommitments: ExactQuantity
}
public enum PlanActualEngine {
    public static func evaluate(
        _ input: PlanActualInput, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<PlanActualCalculation> {
        try context.requireCurrent(current)
        try input.estimate.requireCurrent(current)
        guard input.ledger.spaceID == current.spaceID,
            input.ledger.generation == current.storeGeneration
        else { throw DomainValidationError.conflict }
        try requireBounded(input.records)
        let relatedContext = try PlanningEngineCapture.merge(context, input.estimate.context)
        let context = try capturedContext(relatedContext, input: input)
        var state = PlanActualState(context: context)
        let actuals = try actualComponents(input.ledger, cutoff: nil)
        let currentActuals = try actualComponents(input.ledger, cutoff: context.cutoff)
        let (input, inactive) = try withoutInactiveLinks(input, actuals: actuals)
        state.gaps = inactive
        try validateLinks(input, actuals: actuals, space: context.basis.spaceID)
        guard let estimate = input.estimate.value else {
            return try FinancialCalculationResult(
                context: context, formula: "plan-actual-v1", value: nil, gaps: input.estimate.gaps)
        }
        let selected = Set(estimate.components.keys)
        let active = input.records.links.filter { $0.metadata.state.hasFinancialEffect }
        for link in active where !selected.contains(link.cost.id) {
            state.gaps.append("plan link outside the selected estimate \(link.id.rawValue)")
        }
        var deposits = PlanDepositState(
            context: context, input: input, actuals: actuals, currentActuals: currentActuals)
        try deposits.validate()
        for link in active where selected.contains(link.cost.id) {
            guard let part = currentActuals[link.actual.id] else { continue }
            // The returns and retentions of a cost with an exposure are valued from its accepted settlements.
            if deposits.settles(link, purpose: part.purpose) { continue }
            try state.include(
                link, purpose: part.purpose,
                intent: estimate.intentComponents.contains(link.cost.id))
        }
        try state.requireRefundsWithinPayments()
        try deposits.project(selected: selected)
        state.exposure = deposits.exposure
        state.disputed = deposits.disputed
        state.refunds = try state.refunds.adding(deposits.refundedTotal)
        state.consumed = try state.consumed.adding(deposits.retainedTotal)
        state.gaps += deposits.gaps
        try includeCommitments(input, state: &state)
        return try FinancialCalculationResult(
            context: context, formula: "plan-actual-v1",
            value: state.result(estimate: input.estimate.value), gaps: input.estimate.gaps + state.gaps)
    }
    private static func capturedContext(
        _ related: FinancialCalculationContext, input: PlanActualInput
    ) throws -> FinancialCalculationContext {
        return try related.capturing(
            FinancialLedgerCapture.records(input.ledger)
                + input.records.costs.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.records.links.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.records.exposures.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.records.depositSettlements.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
                + input.records.commitments.map {
                    FinancialInputCapture.record($0.obligation.id, metadata: $0.obligation.metadata)
                })
    }
    /// A removed record, or a record corrected below the total of its links, keeps its links but they pay nothing.
    /// Returns the input without those links and one gap for each.
    static func withoutInactiveLinks(
        _ input: PlanActualInput, actuals: Components
    ) throws -> (PlanActualInput, gaps: [String]) {
        let removed = Set(
            input.ledger.events.filter { !$0.metadata.state.hasFinancialEffect }.flatMap { $0.components.map(\.id) })
        var gaps: [EntityID<PlanActualLink>: String] = [:]
        let grouped = Dictionary(
            grouping: input.records.links.filter { $0.metadata.state.hasFinancialEffect }, by: \.actual)
        for (reference, links) in grouped {
            if let actual = actuals[reference.id] {
                let sum = try PlanningValidation.total(links.map(\.share), currency: actual.amount.currency)
                guard sum.amount > actual.amount.amount else { continue }
                for link in links { gaps[link.id] = "plan link above the record amount \(link.id.rawValue)" }
            } else if removed.contains(reference.id) {
                for link in links { gaps[link.id] = "plan link to a removed record \(link.id.rawValue)" }
            }
        }
        var records = input.records
        records.links.removeAll { gaps[$0.id] != nil }
        return (
            .init(estimate: input.estimate, ledger: input.ledger, records: records),
            gaps.keys.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }.compactMap { gaps[$0] }
        )
    }
    static func requireBounded(_ records: PlanActualRecords) throws {
        let sizes = [
            records.costs.count, records.links.count, records.exposures.count,
            records.depositSettlements.count, records.commitments.count,
        ]
        guard sizes.allSatisfy({ $0 <= 10000 }) else { throw DomainValidationError.outOfRange("plan calculation size") }
    }
    static func includeCommitments(_ input: PlanActualInput, state: inout PlanActualState) throws {
        try PlanningValidation.unique(input.records.commitments.map(\.obligation.id))
        for commitment in input.records.commitments {
            try commitment.obligation.metadata.require(spaceID: state.context.basis.spaceID)
            guard commitment.obligation.metadata.state.hasFinancialEffect else { continue }
            guard case .plan(let owner) = commitment.obligation.terms.owner,
                let status = input.estimate.value?.plans[owner.id]
            else {
                throw DomainValidationError.missingReference("commitment plan")
            }
            if commitment.item.direction == .payable {
                try state.includeCommitment(commitment.item.remaining, cancelled: status == .cancelled)
            }
        }
    }
    typealias Components = [EntityID<EventComponent>: EventComponent]
    static func actualComponents(
        _ ledger: LedgerBook, cutoff: FinancialDate?
    ) throws -> Components {
        let parts = ledger.events.filter { event in
            event.metadata.state.hasFinancialEffect && (cutoff.map { event.dates.financialDate <= $0 } ?? true)
        }
        .flatMap(\.components)
        try PlanningValidation.unique(parts.map(\.id))
        return Dictionary(uniqueKeysWithValues: parts.map { ($0.id, $0) })
    }
    static func validateLinks(
        _ input: PlanActualInput, actuals: [EntityID<EventComponent>: EventComponent],
        space: SpaceID
    ) throws {
        try PlanningValidation.unique(input.records.links.map(\.id))
        try PlanningValidation.unique(input.records.costs.map(\.id))
        let costs = Dictionary(uniqueKeysWithValues: input.records.costs.map { ($0.id, $0) })
        for cost in input.records.costs { try cost.metadata.require(spaceID: space) }
        for link in input.records.links {
            try link.metadata.require(spaceID: space)
            guard let cost = costs[link.cost.id] else { throw DomainValidationError.missingReference("plan cost") }
            guard !link.metadata.state.hasFinancialEffect || cost.metadata.state.hasFinancialEffect else {
                throw DomainValidationError.invalidState("plan link to trashed cost")
            }
        }
        let grouped = Dictionary(
            grouping: input.records.links.filter { $0.metadata.state.hasFinancialEffect }, by: \.actual)
        for (reference, links) in grouped.inIdentifierOrder() {
            guard let actual = actuals[reference.id] else {
                throw DomainValidationError.missingReference("active plan actual")
            }
            guard
                [.expense, .fee, .refund, .depositExposure, .depositReturn, .retainedDeposit].contains(actual.purpose)
            else {
                throw DomainValidationError.invalidValue("ineligible plan actual")
            }
            if PlanDepositState.purposes.contains(actual.purpose) {
                for link in links {
                    guard costs[link.cost.id]?.definition.kind == .deposit else {
                        throw DomainValidationError.invalidValue("plan actual purpose")
                    }
                }
            }
            try PlanActualLink.validate(links, actual: reference, available: actual.amount)
        }
    }
}
