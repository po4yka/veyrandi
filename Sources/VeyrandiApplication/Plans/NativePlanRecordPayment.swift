public import VeyrandiCore

extension NativePlanRecords {
    public struct UnpaidStage: Hashable, Sendable {
        public let stage: NativePlanStage
        public let left: Money
    }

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

    public static func linkNewRecord(
        _ event: EntityID<LedgerEvent>, payment: NativeEntryPlanPayment, plans: [NativePlan],
        read: FinancialEngineRead, context: NativePlanFundingContext
    ) throws -> Link {
        guard let plan = plans.first(where: { $0.id == payment.plan }),
            let record = read.ledger.events.first(where: { $0.id == event && $0.metadata.state.isActive }),
            let stageRecord = plan.stages.first(where: { $0.id == payment.stage }),
            stageRecord.refundable == payment.refundable,
            let part = component(in: record, plan: plan, stage: payment.stage, role: .payment),
            stageRecord.amount.currency == part.amount.currency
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
