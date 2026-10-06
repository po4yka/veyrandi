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
            if purpose == .refund { consumed = try consumed.subtracting(amount) }
        } else {
            if purpose != .retainedDeposit {
                gross = try gross.adding(amount)
                if intent { intentGross = try intentGross.adding(amount) }
            }
            if purpose != .depositExposure { consumed = try consumed.adding(amount) }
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
            survivingCommitments: commitments)
    }
}
