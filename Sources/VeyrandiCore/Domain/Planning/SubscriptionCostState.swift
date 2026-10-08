struct SubscriptionCostState {
    let context: FinancialCalculationContext
    var paid: ExactQuantity
    var scheduled: [ExactEstimateRange] = []
    var normalized: [ExactEstimateRange] = []
    var dates: [FinancialDate] = []
    var gaps: [String] = []
    init(context: FinancialCalculationContext) {
        self.context = context
        paid = PlanningEngineArithmetic.zero(context.reportingCurrency)
    }
    mutating func schedule(_ slot: CalendarSlot, charge: EstimateRange) throws {
        let selected = try slot.amountOverride.map { try EstimateRange(low: $0, target: $0, high: $0) } ?? charge
        scheduled.append(try convert(selected))
        dates.append(slot.key.slot)
    }
    mutating func convert(_ range: EstimateRange) throws -> ExactEstimateRange {
        let result = try ExactEstimateRange(
            low: range.low.flatMap { try context.converted($0) },
            target: range.target.flatMap { try context.converted($0) },
            high: range.high.flatMap { try context.converted($0) })
        if result.target == nil { gaps.append("subscription unknown charge or FX") }
        return result
    }
    mutating func actual(_ money: Money, refund: Bool) throws {
        guard let quantity = try context.converted(money) else {
            gaps.append("subscription actual FX")
            return
        }
        paid = try refund ? paid.subtracting(quantity) : paid.adding(quantity)
    }
    mutating func normalize(_ input: SubscriptionCostInput) throws {
        let date = min(context.cutoff, input.period.end)
        if input.records.access.contains(where: {
            $0.metadata.state.hasFinancialEffect && $0.kind == .trial && $0.dates.contains(date)
        }) {
            let zero = PlanningEngineArithmetic.zero(context.reportingCurrency)
            normalized.append(ExactEstimateRange(low: zero, target: zero, high: zero))
            return
        }
        let terms = input.records.terms.filter { $0.metadata.state.hasFinancialEffect }
        let recurrences = input.records.recurrenceTerms.filter { $0.terms.metadata.state.hasFinancialEffect }
        guard let current = terms.first(where: { $0.effective.contains(date) }),
            let recurrence = recurrences.first(where: { $0.terms.effective.contains(date) })
        else {
            // Terms that all ended before the date mean the subscription costs nothing then; a hole or a start
            // after the date stays unknown.
            let termsEnded = !terms.isEmpty && terms.allSatisfy { $0.effective.end < date }
            let recurrencesEnded = !recurrences.isEmpty && recurrences.allSatisfy { $0.terms.effective.end < date }
            if termsEnded && recurrencesEnded {
                let zero = PlanningEngineArithmetic.zero(context.reportingCurrency)
                normalized.append(ExactEstimateRange(low: zero, target: zero, high: zero))
            } else {
                gaps.append("subscription current normalization terms")
            }
            return
        }
        let amount = try convert(current.charge)
        let factor = try monthlyFactor(recurrence.terms.settings.schedule)
        normalized.append(
            try ExactEstimateRange(
                low: amount.low?.scaled(by: factor),
                target: amount.target?.scaled(by: factor), high: amount.high?.scaled(by: factor)))
    }
    func monthlyFactor(_ schedule: RecurrenceSchedule) throws -> ExactRational {
        let interval: Int
        let daysPerMonth = try ExactRational(numerator: ExactDecimal("146097"), denominator: ExactDecimal("4800"))
        switch schedule {
        case .monthly(let every, _): return try .one.divided(by: ExactRational(ExactDecimal(String(every))))
        case .yearly(let every, _, _):
            return try .one.divided(
                by: ExactRational(ExactDecimal(String(every))).multiplied(by: ExactRational(ExactDecimal("12"))))
        case .daily(let every), .interval(let every): interval = every
        case .weekly(let every, let weekdays):
            return try daysPerMonth.multiplied(by: ExactRational(ExactDecimal(String(weekdays.count))))
                .divided(
                    by: ExactRational(ExactDecimal(String(every))).multiplied(by: ExactRational(ExactDecimal("7"))))
        }
        return try daysPerMonth.divided(by: ExactRational(ExactDecimal(String(interval))))
    }
    func result(days: (active: Int, trial: Int)) throws -> SubscriptionCostCalculation {
        let costState = PlanCostState(context: context)
        return try SubscriptionCostCalculation(
            actual: paid, scheduled: costState.total(scheduled),
            normalizedMonthly: normalized.isEmpty ? ExactEstimateRange() : costState.total(normalized),
            activeDays: days.active, trialDays: days.trial, scheduledDates: dates)
    }
}
