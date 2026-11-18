public import Foundation
public import VeyrandiCore

public enum NativePlanNextAction: Hashable, Sendable {
    case finish
    case setPrice
    case pay(stage: EntityID<PaymentStage>, day: FinancialDate)
    case recordPayment
    case allPaid
}

/// The estimate of one plan in one currency. A known amount stays visible when some part is unknown.
public struct NativePlanCostFigures: Hashable, Sendable {
    public let currency: Currency
    /// The known cash need; nil when no price is known.
    public let cash: Money?
    public let consumed: Money?
    public let refundable: Money?
    public let required: Money?
    public let optional: Money?
    /// The amount of each priced line, quantity and frequency included.
    public let lines: [EntityID<CostComponent>: Money]
    /// False while a price or a rate is missing.
    public let complete: Bool
}

/// A payment link or a funding use that Core leaves out: its record was removed, or was corrected below the
/// linked total. The link stays and shows as a gap (owner decision 1).
public struct NativeInactiveLink: Hashable, Sendable, Identifiable {
    public enum Reason: Hashable, Sendable { case removedRecord, aboveRecord }
    public let id: UUID
    public let amount: Money
    public let reason: Reason
    /// The financial date of the record, to name it without an identifier.
    public let recordDate: FinancialDate?
}

/// What a plan page, the Plans summary, and a funding sheet read. One function computes it.
public struct NativePlanFigures: Hashable, Sendable {
    public let cost: NativePlanCostFigures
    public let paid: Money
    /// Target minus paid, floored at zero. Nil while no price is known or a payment is inactive.
    public let stillToPay: Money?
    /// Money assigned and not used, never above what is still to pay.
    public let assigned: Money
    /// Money held above what is still to pay. It stays reserved until the user releases it.
    public let extra: Money
    public let shortage: Money?
    /// Paid refundable deposits that have not returned and were not retained.
    public let exposure: Money
    public let paidByStage: [EntityID<PaymentStage>: Money]
    public let nextAction: NativePlanNextAction?
    /// The payments that count for nothing, each with its reason. Empty in the usual case.
    public let inactivePayments: [NativeInactiveLink]
}

/// The active and on-hold plans of one view in the reporting currency. Each figure is the sum of plan figures.
public struct NativePlanPortfolio: Hashable, Sendable {
    public let count: Int
    public let estimated: Money
    public let paid: Money
    public let stillToPay: Money
    public let assigned: Money
    public let shortage: Money
    public let exposure: Money
    /// True when a counted plan has no price, or a price or a rate is missing.
    public let partial: Bool
    /// The figures of every plan of the view, for its list row.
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
        return .init(
            count: counted.count, estimated: try sum(\.cost.cash), paid: try sum(\.paid),
            stillToPay: try sum(\.stillToPay), assigned: try sum(\.assigned), shortage: try sum(\.shortage),
            exposure: try sum(\.exposure),
            partial: counted.contains { !$0.cost.complete || !$0.inactivePayments.isEmpty }, plans: figures)
    }

    /// Evaluates a plan through the Core plan engines. The figures report in `reporting`.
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
        let actual = try PlanActualEngine.evaluate(
            .init(
                estimate: estimate, ledger: read.ledger,
                records: NativePlanProjection.actualRecords(plan, spaceID: read.ledger.spaceID)),
            context: context, current: read.basis)
        let paid = try money(actual.value?.grossPaid, currency: reporting) ?? Money(.zero, currency: reporting)
        let (held, unused) = try outstanding(plan, read: read, cutoff: cutoff, selected: selected, context: context)
        let inactive = inactivePayments(plan, gaps: actual.gaps, consumption: unused, ledger: read.ledger)
        let still: Money?
        if let cash = cost.cash, inactive.isEmpty {
            let left = try cash.subtracting(paid)
            still = left.amount.isNegative ? Money(.zero, currency: reporting) : left
        } else {
            still = nil
        }
        let assigned = still.map { $0.amount < held.amount ? $0 : held } ?? held
        let extra = try held.subtracting(assigned)
        let shortage = try still.map { try $0.subtracting(assigned) }
        let paidByStage = try stagePayments(plan, without: Set(inactive.map(\.id)))
        return .init(
            cost: cost, paid: paid, stillToPay: still, assigned: assigned, extra: extra, shortage: shortage,
            exposure: try exposure(plan, context: context, currency: reporting), paidByStage: paidByStage,
            nextAction: nextAction(plan, cost: cost, still: still, paidByStage: paidByStage, today: cutoff),
            inactivePayments: inactive)
    }

    /// The payments that Core left out: by its link gaps, and by the funding consumption that does not count.
    private static func inactivePayments(
        _ plan: NativePlan, gaps: [String], consumption: Set<EntityID<EventComponent>>, ledger: LedgerBook
    ) -> [NativeInactiveLink] {
        var reasons: [UUID: NativeInactiveLink.Reason] = [:]
        // Core reports a gap as text that ends with the link identity.
        let kinds: [(String, NativeInactiveLink.Reason)] = [
            ("plan link to a removed record ", .removedRecord), ("plan link above the record amount ", .aboveRecord),
        ]
        for gap in gaps {
            for (prefix, reason) in kinds where gap.hasPrefix(prefix) {
                if let id = UUID(uuidString: String(gap.dropFirst(prefix.count))) { reasons[id] = reason }
            }
        }
        return plan.payments.compactMap { payment in
            let event = ledger.events.first { $0.id == payment.event }
            let removed = event.map { !$0.metadata.state.hasFinancialEffect } ?? true
            let unused = payment.role == .payment && consumption.contains(payment.component)
            guard
                let reason = reasons[payment.id.rawValue] ?? (unused ? (removed ? .removedRecord : .aboveRecord) : nil)
            else { return nil }
            return .init(
                id: payment.id.rawValue, amount: payment.amount, reason: reason,
                recordDate: event?.dates.financialDate)
        }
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
        // The exact lines are summed and the sum is rounded once, as the option comparison does.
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

    /// Exact outstanding funding of the plan owner, converted to the reporting currency at the selected rates,
    /// and the records of its uses that do not count as consumption.
    private static func outstanding(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, selected: [ExchangeRateBasis],
        context: FinancialCalculationContext
    ) throws -> (held: Money, unused: Set<EntityID<EventComponent>>) {
        let zero = Money(.zero, currency: context.reportingCurrency)
        let planning = read.ledger.planning
        let owned = planning.allocations.filter { $0.target.id == plan.fundingTarget }
        guard !owned.isEmpty else { return (zero, []) }
        var records = FundingRecords()
        records.targets = planning.targets
        records.allocations = planning.allocations
        records.uses = planning.uses
        records.rates = selected
        let run = try FundingEngine.evaluate(
            read: read.fundingRead(cutoff: cutoff, reportingCurrency: context.reportingCurrency, records: records),
            currentReadBasis: read.basis)
        var total = MoneyCalculations.quantity(zero)
        for allocation in owned {
            guard let left = run.outstanding[allocation.id],
                let converted = try context.converted(left)
            else { continue }
            total = try total.adding(converted)
        }
        let ownedIDs = Set(owned.map(\.id))
        let unused = planning.uses.compactMap { use -> EntityID<EventComponent>? in
            guard ownedIDs.contains(use.allocation.id), case .consumed(let reference) = use.kind,
                run.inactiveConsumption.contains(reference)
            else { return nil }
            return reference.id
        }
        return (try money(total, currency: context.reportingCurrency) ?? zero, Set(unused))
    }

    private static func stagePayments(
        _ plan: NativePlan, without inactive: Set<UUID>
    ) throws -> [EntityID<PaymentStage>: Money] {
        var paid: [EntityID<PaymentStage>: Money] = [:]
        for payment in plan.payments where payment.role == .payment && !inactive.contains(payment.id.rawValue) {
            guard let stage = payment.stage else { continue }
            paid[stage] = try paid[stage]?.adding(payment.amount) ?? payment.amount
        }
        return paid
    }

    private static func exposure(
        _ plan: NativePlan, context: FinancialCalculationContext, currency: Currency
    ) throws -> Money {
        var total = MoneyCalculations.quantity(Money(.zero, currency: currency))
        for stage in plan.stages where stage.refundable {
            let links = plan.payments.filter { $0.stage == stage.id }
            func sum(_ role: NativePlanPaymentRole) throws -> Money {
                try links.filter { $0.role == role }.reduce(Money(.zero, currency: stage.amount.currency)) {
                    try $0.adding($1.amount)
                }
            }
            let amounts = try DepositExposureAmounts(
                paid: sum(.payment), returned: sum(.depositReturned), retained: sum(.depositRetained),
                disputed: Money(.zero, currency: stage.amount.currency))
            guard let converted = try context.converted(amounts.outstanding) else { continue }
            total = try total.adding(converted)
        }
        return try money(total, currency: currency) ?? Money(.zero, currency: currency)
    }

    private static func nextAction(
        _ plan: NativePlan, cost: NativePlanCostFigures, still: Money?,
        paidByStage: [EntityID<PaymentStage>: Money], today: FinancialDate
    ) -> NativePlanNextAction? {
        guard plan.status != .cancelled, plan.status != .completed else { return nil }
        if plan.status == .draft { return .finish }
        if !cost.complete || cost.cash == nil { return .setPrice }
        let dueBy = try? today.adding(days: 14)
        let upcoming = plan.stages.filter { stage in
            guard let due = stage.dueDate, let dueBy, due <= dueBy else { return false }
            return (paidByStage[stage.id]?.amount ?? .zero) < stage.amount.amount
        }
        .compactMap { stage in stage.dueDate.map { (day: $0, stage: stage.id) } }
        .min { ($0.day, $0.stage.rawValue.uuidString) < ($1.day, $1.stage.rawValue.uuidString) }
        if let upcoming { return .pay(stage: upcoming.stage, day: upcoming.day) }
        return still?.amount.isZero == true ? .allPaid : .recordPayment
    }
}
