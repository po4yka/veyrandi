import Foundation

struct PlanActualState {
    let context: FinancialCalculationContext
    var gross: ExactQuantity
    var intentGross: ExactQuantity
    var cancelledCommitments: ExactQuantity
    var refunds: ExactQuantity
    var consumed: ExactQuantity
    var exposure: ExactQuantity
    var disputed: ExactQuantity
    var commitments: ExactQuantity
    var paidByCost: [EntityID<CostComponent>: ExactQuantity] = [:]
    var refundedByCost: [EntityID<CostComponent>: ExactQuantity] = [:]
    var gaps: [String] = []
    init(context: FinancialCalculationContext) {
        self.context = context
        gross = PlanningEngineArithmetic.zero(context.reportingCurrency)
        intentGross = gross
        cancelledCommitments = gross
        refunds = gross
        consumed = gross
        exposure = gross
        disputed = gross
        commitments = gross
    }
    mutating func includeCommitment(_ money: Money, cancelled: Bool) throws {
        guard let value = try context.converted(money) else {
            gaps.append("plan commitment FX")
            return
        }
        commitments = try commitments.adding(value)
        if cancelled { cancelledCommitments = try cancelledCommitments.adding(value) }
    }
    mutating func include(_ link: PlanActualLink, purpose: ComponentPurpose, intent: Bool) throws {
        guard let amount = try context.converted(link.share) else {
            gaps.append("plan actual FX \(link.id.rawValue)")
            return
        }
        if purpose == .refund || purpose == .depositReturn {
            refunds = try refunds.adding(amount)
            if purpose == .refund {
                consumed = try consumed.subtracting(amount)
                refundedByCost[link.cost.id] = try (refundedByCost[link.cost.id] ?? zero).adding(amount)
            }
        } else {
            if purpose == .expense || purpose == .fee {
                paidByCost[link.cost.id] = try (paidByCost[link.cost.id] ?? zero).adding(amount)
            }
            if purpose != .retainedDeposit {
                gross = try gross.adding(amount)
                if intent { intentGross = try intentGross.adding(amount) }
            }
            if purpose != .depositExposure { consumed = try consumed.adding(amount) }
        }
    }
    private var zero: ExactQuantity { PlanningEngineArithmetic.zero(context.reportingCurrency) }
    /// A refund beyond the payments of its cost is data the totals cannot explain, so it is reported, not clamped.
    mutating func requireRefundsWithinPayments() throws {
        let costs = refundedByCost.keys.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
        for cost in costs {
            let paid = paidByCost[cost] ?? zero
            if let refunded = refundedByCost[cost], try refunded.value.compared(to: paid.value) == .orderedDescending {
                gaps.append("plan refund exceeds paid \(cost.rawValue.uuidString)")
            }
        }
    }
    func unpaid(_ estimate: PlanCostCalculation?) throws -> ExactQuantity? {
        guard gaps.isEmpty else { return nil }
        guard let cash = estimate?.intentCash.target else { return nil }
        let need = PlanningEngineArithmetic.positive(try cash.subtracting(intentGross))
        let activeCommitments = try commitments.subtracting(cancelledCommitments)
        let required =
            try need.value.compared(to: activeCommitments.value) == .orderedAscending ? activeCommitments : need
        return try required.adding(cancelledCommitments)
    }
    func result(estimate: PlanCostCalculation?) throws -> PlanActualCalculation {
        let net = try gross.subtracting(refunds)
        return try PlanActualCalculation(
            grossPaid: gross, refunded: refunds, netCashPaid: net, consumed: consumed,
            refundableExposure: exposure, disputed: disputed,
            variance: gaps.isEmpty ? estimate?.consumed.target.map { try consumed.subtracting($0) } : nil,
            unpaidCash: try unpaid(estimate),
            payableCommitments: commitments, survivingCommitments: cancelledCommitments)
    }
}
