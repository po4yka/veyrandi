public import Foundation
public import VeyrandiCore

public enum NativePlanNextAction: Hashable, Sendable {
    case finish
    case setPrice
    case pay(stage: EntityID<PaymentStage>, day: FinancialDate)
    case recordPayment
    case allPaid
}

public struct NativePlanCostFigures: Hashable, Sendable {
    public let currency: Currency
    public let cash: Money?
    public let consumed: Money?
    public let refundable: Money?
    public let required: Money?
    public let optional: Money?
    public let lines: [EntityID<CostComponent>: Money]
    public let complete: Bool
}

public struct NativePlanFigures: Hashable, Sendable {
    public let cost: NativePlanCostFigures
    public let paid: Money?
    public let stillToPay: Money?
    public let assigned: Money?
    public let extra: Money?
    public let shortage: Money?
    public let exposure: Money?
    public let paidByStage: [EntityID<PaymentStage>: Money]
    public let nextAction: NativePlanNextAction?
    public let inactivePayments: [NativeInactiveLink]
}

public struct NativePlanPortfolio: Hashable, Sendable {
    public let count: Int
    public let estimated: Money
    public let paid: Money
    public let stillToPay: Money
    public let assigned: Money
    public let shortage: Money
    public let exposure: Money?
    public let partial: Bool
    public let drafts: Int
    public let draftsEstimated: Money?
    public let plans: [UUID: NativePlanFigures]
}

public enum NativePlanAnalysis {
    public static func portfolio(
        _ plans: [NativePlan], read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis],
        reporting: Currency
    ) throws -> NativePlanPortfolio {
        let zero = Money(.zero, currency: reporting)
        var figures: [UUID: NativePlanFigures] = [:]
        for plan in plans {
            figures[plan.id] = try evaluate(plan, read: read, cutoff: cutoff, rates: rates, reporting: reporting)
        }
        let counted = plans.filter { $0.status == .active || $0.status == .onHold }.compactMap { figures[$0.id] }
        func sum(_ value: (NativePlanFigures) -> Money?) throws -> Money {
            try counted.compactMap(value).reduce(zero) { try $0.adding($1) }
        }
        let drafts = plans.filter { $0.status == .draft }.compactMap { figures[$0.id] }
        let draftsComplete = !drafts.isEmpty && drafts.allSatisfy { $0.cost.complete && $0.cost.cash != nil }
        return .init(
            count: counted.count, estimated: try sum(\.cost.cash), paid: try sum(\.paid),
            stillToPay: try sum(\.stillToPay), assigned: try sum(\.assigned), shortage: try sum(\.shortage),
            exposure: counted.contains { $0.exposure == nil } ? nil : try sum(\.exposure),
            partial: counted.contains {
                !$0.cost.complete || !$0.inactivePayments.isEmpty || $0.exposure == nil || $0.paid == nil
                    || $0.assigned == nil
            },
            drafts: drafts.count,
            draftsEstimated: draftsComplete
                ? try drafts.compactMap(\.cost.cash).reduce(zero) { try $0.adding($1) } : nil,
            plans: figures)
    }

    public static func evaluate(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis],
        reporting: Currency
    ) throws -> NativePlanFigures {
        let selected = try NativeGoalAnalysis.selectedRates(rates, cutoff: cutoff)
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: reporting, rates: selected)
        let estimate = try NativePlanProjection.evaluate(
            plan, option: plan.selectedOption, context: context, read: read)
        let cost = try costFigures(plan, estimate: estimate, currency: reporting)
        let (held, unused) = try outstanding(plan, read: read, cutoff: cutoff, selected: selected, context: context)
        let selectedPayments = try NativePlanPaymentRead(
            plan: plan, ledger: read.ledger, cutoff: cutoff, unused: unused)
        let actual = try PlanActualEngine.evaluate(
            .init(
                estimate: estimate, ledger: read.ledger,
                records: NativePlanProjection.actualRecords(
                    plan, payments: selectedPayments, spaceID: read.ledger.spaceID)),
            context: context, current: read.basis)
        let missingRate = actual.gaps.contains { $0.hasPrefix("plan actual FX ") }
        let paid = missingRate ? nil : try money(actual.value?.grossPaid, currency: reporting)
        let inactive = selectedPayments.inactive
        let exposure: Money?
        if !plan.stages.contains(where: { stage in
            stage.refundable && selectedPayments.payments.contains { $0.stage == stage.id }
        }) {
            exposure = Money(.zero, currency: reporting)
        } else if actual.gaps.contains(where: { $0.hasPrefix("deposit exposure FX ") }) {
            exposure = nil
        } else {
            exposure = try money(actual.value?.refundableExposure, currency: reporting)
        }
        let still: Money?
        if plan.wishlist == .boughtWithoutRecord {
            still = Money(.zero, currency: reporting)
        } else if let cash = cost.cash, let paid, inactive.isEmpty, exposure != nil {
            let left = try cash.subtracting(paid)
            still = left.amount.isNegative ? Money(.zero, currency: reporting) : left
        } else {
            still = nil
        }
        let assigned = held.map { reserve in
            still.map { $0.amount < reserve.amount ? $0 : reserve } ?? reserve
        }
        let extra = try assigned.flatMap { try held?.subtracting($0) }
        let shortage = try assigned.flatMap { try still?.subtracting($0) }
        let paidByStage = try stagePayments(selectedPayments.payments)
        return .init(
            cost: cost, paid: paid, stillToPay: still, assigned: assigned, extra: extra, shortage: shortage,
            exposure: exposure, paidByStage: paidByStage,
            nextAction: paid == nil
                ? nil : try nextAction(plan, cost: cost, still: still, paidByStage: paidByStage, today: cutoff),
            inactivePayments: inactive)
    }

    private static func money(_ quantity: ExactQuantity?, currency: Currency) throws -> Money? {
        guard let quantity else { return nil }
        return try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits)).money
    }

    private static func costFigures(
        _ plan: NativePlan, estimate: FinancialCalculationResult<PlanCostCalculation>, currency: Currency
    ) throws -> NativePlanCostFigures {
        guard let value = estimate.value else {
            return .init(
                currency: currency, cash: nil, consumed: nil, refundable: nil, required: nil, optional: nil,
                lines: [:], complete: false)
        }
        var lines: [EntityID<CostComponent>: Money] = [:]
        for (id, range) in value.components {
            if let line = try money(range.target, currency: currency) { lines[id] = line }
        }
        let optionalIDs = Set(plan.selectedCosts.filter { !$0.required }.map(\.id))
        func sum(_ include: (EntityID<CostComponent>) -> Bool) throws -> Money? {
            let parts = value.components.filter { value.additive.contains($0.key) && include($0.key) }
                .compactMap(\.value.target)
            guard let first = parts.first else { return nil }
            return try money(parts.dropFirst().reduce(first) { try $0.adding($1) }, currency: currency)
        }
        let deposits = value.kinds.filter { $0.value == .deposit }.keys
        return .init(
            currency: currency, cash: try sum { _ in true },
            consumed: try sum { !deposits.contains($0) }, refundable: try sum { deposits.contains($0) },
            required: try sum { !optionalIDs.contains($0) && !deposits.contains($0) },
            optional: try sum { optionalIDs.contains($0) }, lines: lines, complete: estimate.gaps.isEmpty)
    }

    private static func outstanding(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, selected: [ExchangeRateBasis],
        context: FinancialCalculationContext
    ) throws -> (held: Money?, unused: Set<EntityID<EventComponent>>) {
        let zero = Money(.zero, currency: context.reportingCurrency)
        let planning = read.ledger.planning
        let owned = planning.allocations.filter { $0.target.id == plan.fundingTarget }
        guard !owned.isEmpty else { return (zero, []) }
        let run = try NativePlanFundingPreparation.run(
            read, cutoff: cutoff, currency: context.reportingCurrency, rates: selected)
        var total = MoneyCalculations.quantity(zero)
        var complete = true
        for allocation in owned {
            guard let left = run.outstanding[allocation.id], !left.amount.isZero else { continue }
            guard let converted = try context.converted(left) else {
                complete = false
                continue
            }
            total = try total.adding(converted)
        }
        let ownedIDs = Set(owned.map(\.id))
        let unused = planning.uses.compactMap { use -> EntityID<EventComponent>? in
            guard ownedIDs.contains(use.allocation.id), case .consumed(let reference) = use.kind,
                run.inactiveConsumption.contains(reference)
            else { return nil }
            return reference.id
        }
        return (complete ? try money(total, currency: context.reportingCurrency) : nil, Set(unused))
    }

    private static func stagePayments(_ payments: [NativePlanPayment]) throws -> [EntityID<PaymentStage>: Money] {
        var paid: [EntityID<PaymentStage>: Money] = [:]
        for payment in payments where payment.role == .payment {
            guard let stage = payment.stage else { continue }
            paid[stage] = try paid[stage]?.adding(payment.amount) ?? payment.amount
        }
        return paid
    }

    private static func nextAction(
        _ plan: NativePlan, cost: NativePlanCostFigures, still: Money?,
        paidByStage: [EntityID<PaymentStage>: Money], today: FinancialDate
    ) throws -> NativePlanNextAction? {
        guard plan.status != .cancelled, plan.status != .completed, plan.wishlist != .boughtWithoutRecord else {
            return nil
        }
        if plan.status == .draft { return .finish }
        if !cost.complete || cost.cash == nil { return .setPrice }
        let dueBy = try today.adding(days: 14)
        let upcoming = plan.stages.filter { stage in
            guard !plan.waivedStages.contains(stage.id), let due = stage.dueDate, due <= dueBy else { return false }
            return (paidByStage[stage.id]?.amount ?? .zero) < stage.amount.amount
        }
        .compactMap { stage in stage.dueDate.map { (day: $0, stage: stage.id) } }
        .min { ($0.day, $0.stage.rawValue.uuidString) < ($1.day, $1.stage.rawValue.uuidString) }
        if let upcoming { return .pay(stage: upcoming.stage, day: upcoming.day) }
        return still?.amount.isZero == true ? .allPaid : .recordPayment
    }
}
