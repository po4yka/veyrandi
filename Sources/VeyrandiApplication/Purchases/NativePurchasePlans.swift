public import Foundation
public import VeyrandiCore

/// The stored names of a saved installment plan, in the language of the person who saves it.
public struct NativeInstallmentNames: Sendable {
    public let fees: String
    public let interest: String
    /// The name of a stage from its number and the count of payments.
    public let payment: @Sendable (Int, Int) -> String

    public init(fees: String, interest: String, payment: @escaping @Sendable (Int, Int) -> String) {
        self.fees = fees
        self.interest = interest
        self.payment = payment
    }
}

/// Connects a purchase decision to its purchase plan. The wait owns the decision and the plan shows it, so one sync
/// after each decision is enough, and a retry after a partial save changes nothing that already saved.
public enum NativePurchasePlans {
    public static func waiting(_ book: NativePurchaseBook) -> [NativePurchaseWait] {
        book.waits.filter { $0.outcome == nil }
    }

    public static func decision(for plan: UUID, in book: NativePurchaseBook) -> NativePurchaseWait? {
        book.waits.last { $0.plan == plan }
    }

    /// Creates the plan on first use and brings it to the state of the decision. Returns the ledger command that
    /// consumes held money when a confirmed record pays a plan that holds some.
    public static func sync(
        _ wait: NativePurchaseWait, in book: inout NativeLifeBook, read: FinancialEngineRead,
        context: NativePlanFundingContext
    ) throws -> LedgerCommand? {
        let instant = context.instant
        var plan =
            book.plans.first { $0.id == wait.plan }
            ?? NativePlan(
                id: wait.plan, name: wait.name, kind: .purchase, estimate: wait.price, category: wait.category,
                wishlist: .wanted, createdAt: instant, updatedAt: instant)
        var command: LedgerCommand?
        switch wait.outcome {
        case nil:
            plan.wishlist = .wanted
            if plan.status == .cancelled {
                plan = try NativePlanLifecycle.transition(plan, to: .draft, reason: nil, at: instant)
            }
        case .skipped, .removed:
            plan.wishlist = .removed
            // A completed plan stays completed; it can only be reopened.
            if plan.status != .cancelled, plan.status != .completed {
                plan = try NativePlanLifecycle.transition(plan, to: .cancelled, reason: nil, at: instant)
            }
        case .bought(let event):
            plan = try activated(plan, at: instant)
            if let event {
                let others = book.plans.filter { $0.id != plan.id }
                (plan, command) = try confirm(event, plan: plan, others: others, read: read, context: context)
            } else {
                plan.wishlist = .wanted
            }
        }
        try NativeLifeRules.validate(plan)
        if let index = book.plans.firstIndex(where: { $0.id == plan.id }) {
            book.plans[index] = plan
        } else {
            book.plans.append(plan)
        }
        return command
    }

    private static func activated(_ plan: NativePlan, at instant: Date) throws -> NativePlan {
        guard plan.status == .draft || plan.status == .cancelled else { return plan }
        return try NativePlanLifecycle.transition(plan, to: .active, reason: nil, at: instant)
    }

    /// Links the whole record once. The person confirmed the purchase, so its costs count as delivered, and the plan
    /// completes unless a stage still waits for a payment.
    private static func confirm(
        _ event: EntityID<LedgerEvent>, plan: NativePlan, others: [NativePlan], read: FinancialEngineRead,
        context: NativePlanFundingContext
    ) throws -> (NativePlan, LedgerCommand?) {
        guard let record = read.ledger.events.first(where: { $0.id == event && $0.metadata.state.isActive }),
            let part = record.components.first(where: { $0.metadata.state.isActive && $0.purpose == .expense })
        else { throw DomainValidationError.conflict }
        var next = plan
        if !plan.payments.contains(where: { $0.event == event && $0.role == .payment }) {
            let request = NativePlanRecords.Request(record, amount: part.amount, stage: nil, role: .payment)
            next = try NativePlanRecords.planWithLink(
                request, plan: plan, plans: others + [plan], read: read, instant: context.instant)
        }
        let used = FundingUseKind.consumed(.init(spaceID: read.ledger.spaceID, id: part.id))
        let command =
            read.ledger.planning.uses.contains { $0.kind == used }
            ? nil
            : try NativePlanFundingPreparation.consume(
                plan, amount: part.amount, component: part.id, read: read, context: context)
        next.wishlist = .bought(event: event)
        guard next.status != .completed else { return (next, command) }
        next.fulfilledCosts.formUnion(next.selectedCosts.map(\.id) + [next.statedCost])
        if try NativePlanLifecycle.completion(next, read: read, cutoff: context.cutoff).canComplete {
            next = try NativePlanLifecycle.complete(next, read: read, cutoff: context.cutoff, at: context.instant)
        }
        return (next, command)
    }

    /// An active purchase plan whose stages are the stated payments. The costs are the price and the stated fees and
    /// interest, so the price counts once and each payment is an obligation, not another purchase.
    public static func installmentPlan(
        for wait: NativePurchaseWait, terms: NativePayInParts, names: NativeInstallmentNames, at instant: Date
    ) throws -> NativePlan {
        let preview: NativePayInPartsPreview
        switch try NativePayInPartsSchedule.preview(price: wait.price, terms: terms) {
        case .success(let value): preview = value
        case .failure(let gap): throw gap
        }
        var costs = [NativePlanCost(name: wait.name, price: wait.price)]
        if let fees = terms.fees, fees.isPositive { costs.append(.init(name: names.fees, kind: .fee, price: fees)) }
        if let interest = terms.interest, interest.isPositive {
            costs.append(.init(name: names.interest, kind: .fee, price: interest))
        }
        let stages = preview.payments.enumerated().map { index, payment in
            NativePlanStage(name: names.payment(index + 1, terms.count), amount: payment.total, dueDate: payment.day)
        }
        let plan = NativePlan(
            id: wait.plan, name: wait.name, kind: .purchase, status: .active, targetDate: preview.payments.last?.day,
            category: wait.category, wishlist: .wanted, costs: costs, stages: stages,
            history: [.init(status: .active, at: instant)], createdAt: instant, updatedAt: instant)
        try NativeLifeRules.validate(plan)
        return plan
    }

    /// Saves an installment plan. A plan that already exists takes the costs and the stages, and keeps the rest.
    public static func adopt(_ installment: NativePlan, in book: inout NativeLifeBook, at instant: Date) throws {
        guard let index = book.plans.firstIndex(where: { $0.id == installment.id }) else {
            book.plans.append(installment)
            return
        }
        var plan = try activated(book.plans[index], at: instant)
        plan.costs = installment.costs
        plan.stages = installment.stages
        plan.estimate = nil
        plan.targetDate = installment.targetDate
        plan.updatedAt = max(instant, plan.createdAt)
        try NativeLifeRules.validate(plan)
        book.plans[index] = plan
    }
}
