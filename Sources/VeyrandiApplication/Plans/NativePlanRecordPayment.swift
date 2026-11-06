public import VeyrandiCore

extension NativePlanRecords {
    /// A stage that still needs a payment, and what is left of it.
    public struct UnpaidStage: Hashable, Sendable {
        public let stage: NativePlanStage
        public let left: Money
    }

    /// The first stage with a price that its payments do not cover and that is not waived. A deposit outcome or a
    /// payment in another currency does not pay a stage.
    public static func firstUnpaid(_ plan: NativePlan) throws -> UnpaidStage? {
        for stage in plan.stages where stage.amount.isPositive && !plan.waivedStages.contains(stage.id) {
            let currency = stage.amount.currency
            let paid = try plan.payments
                .filter { $0.role == .payment && $0.stage == stage.id && $0.amount.currency == currency }
                .reduce(Money(.zero, currency: stage.amount.currency)) { try $0.adding($1.amount) }
            if paid.amount < stage.amount.amount {
                return .init(stage: stage, left: try stage.amount.subtracting(paid))
            }
        }
        return nil
    }

    /// Links the whole of a new expense to its stage. The record and the plan live in two stores, so a retry after
    /// any partial save must not consume held money twice or add a second link. Save the plan before the command:
    /// a user who stops before the link is saved then leaves no consumed money without a link.
    public static func linkNewRecord(
        _ event: EntityID<LedgerEvent>, payment: NativeEntryPlanPayment, plans: [NativePlan],
        read: FinancialEngineRead, context: NativePlanFundingContext
    ) throws -> Link {
        guard let plan = plans.first(where: { $0.id == payment.plan }),
            let record = read.ledger.events.first(where: { $0.id == event && $0.metadata.state.isActive }),
            let part = record.components.first(where: { $0.metadata.state.isActive }), part.purpose == .expense,
            plan.stages.first(where: { $0.id == payment.stage })?.amount.currency == part.amount.currency
        else { throw DomainValidationError.conflict }
        let stage = payment.stage
        var next = plan
        if !plan.payments.contains(where: { $0.role == .payment && $0.component == part.id && $0.stage == stage }) {
            let request = Request(record, amount: part.amount, stage: stage, role: .payment)
            next = try planWithLink(request, plan: plan, plans: plans, read: read, instant: context.instant)
        }
        let used = FundingUseKind.consumed(.init(spaceID: read.ledger.spaceID, id: part.id))
        if read.ledger.planning.uses.contains(where: { $0.kind == used }) { return .init(plan: next, command: nil) }
        let command = try NativePlanFundingPreparation.consume(
            plan, amount: part.amount, component: part.id, read: read, context: context)
        return .init(plan: next, command: command)
    }

    /// The plan after the user keeps a new record without its link. A link stays only when the ledger already
    /// consumed held money for the record: that use has no undo here, and without the link the money has no owner.
    public static func planWithoutNewRecord(
        _ event: EntityID<LedgerEvent>, payment: NativeEntryPlanPayment, plan: NativePlan, read: FinancialEngineRead
    ) -> NativePlan {
        let part = read.ledger.events.first { $0.id == event }?.components.first { $0.metadata.state.isActive }
        let used = part.map { FundingUseKind.consumed(.init(spaceID: read.ledger.spaceID, id: $0.id)) }
        if read.ledger.planning.uses.contains(where: { $0.kind == used }) { return plan }
        var next = plan
        next.payments.removeAll { $0.role == .payment && $0.event == event && $0.stage == payment.stage }
        return next
    }
}
