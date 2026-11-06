public import VeyrandiCore

extension NativePlanRecords {
    /// A stage that still needs a payment, and what is left of it.
    public struct UnpaidStage: Hashable, Sendable {
        public let stage: NativePlanStage
        public let left: Money
    }

    /// The first stage with a price that its payments do not cover. A deposit outcome does not pay a stage.
    public static func firstUnpaid(_ plan: NativePlan) throws -> UnpaidStage? {
        for stage in plan.stages where stage.amount.isPositive {
            let paid = try plan.payments.filter { $0.role == .payment && $0.stage == stage.id }
                .reduce(Money(.zero, currency: stage.amount.currency)) { try $0.adding($1.amount) }
            if paid.amount < stage.amount.amount {
                return .init(stage: stage, left: try stage.amount.subtracting(paid))
            }
        }
        return nil
    }

    /// Links the whole of a new expense to its stage. The record and the plan live in two stores, so a retry after
    /// any partial save must not consume held money twice or add a second link.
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
        if plan.payments.contains(where: { $0.role == .payment && $0.component == part.id && $0.stage == stage }) {
            return .init(plan: plan, command: nil)
        }
        let request = Request(record, amount: part.amount, stage: stage, role: .payment)
        let used = FundingUseKind.consumed(.init(spaceID: read.ledger.spaceID, id: part.id))
        if read.ledger.planning.uses.contains(where: { $0.kind == used }) {
            let next = try planWithLink(request, plan: plan, plans: plans, read: read, instant: context.instant)
            return .init(plan: next, command: nil)
        }
        return try link(request, plan: plan, plans: plans, read: read, context: context)
    }
}
