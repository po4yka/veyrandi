/// Normalized subscription cost: a charge times the number of charges in an average month. The month is the mean
/// Gregorian month of 146097 / 4800 days.
public enum SubscriptionNormalization {
    public static func monthlyFactor(_ schedule: RecurrenceSchedule) throws -> ExactRational {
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

    /// The charges in an average year.
    public static func yearlyFactor(_ schedule: RecurrenceSchedule) throws -> ExactRational {
        try monthlyFactor(schedule).multiplied(by: ExactRational(ExactDecimal("12")))
    }

    /// A charge as a monthly amount, rounded half-even to the minor units of its currency.
    public static func monthly(_ charge: Money, schedule: RecurrenceSchedule) throws -> Money {
        try scaled(charge, by: monthlyFactor(schedule))
    }

    /// A charge as a yearly amount, rounded half-even to the minor units of its currency.
    public static func yearly(_ charge: Money, schedule: RecurrenceSchedule) throws -> Money {
        try scaled(charge, by: yearlyFactor(schedule))
    }

    static func scaled(_ money: Money, by factor: ExactRational) throws -> Money {
        let quantity = try MoneyCalculations.quantity(money).scaled(by: factor)
        return try MoneyCalculations.quantize(
            quantity, using: DecimalQuantization(scale: money.currency.minorUnits)
        ).money
    }
}

extension SubscriptionPlan {
    /// The priced terms in effect on a day, if any.
    public func terms(on day: FinancialDate) -> SubscriptionTerms? {
        terms.last { $0.metadata.state.hasFinancialEffect && $0.effective.contains(day) }
    }

    /// The recurrence terms in effect on a day, if any.
    public func recurrence(on day: FinancialDate) -> AnchoredRecurrenceTerms? {
        recurrences.last { $0.terms.metadata.state.hasFinancialEffect && $0.terms.effective.contains(day) }
    }

    /// The planned charge dates inside a window; paused and skipped slots are not charges.
    public func chargeDates(in window: FinancialDateRange) throws -> [FinancialDate] {
        guard subscription.metadata.state.isActive else { return [] }
        let active = recurrences.filter { $0.terms.metadata.state.hasFinancialEffect }
        guard !active.isEmpty else { return [] }
        return try ObligationCalendar.expand(rule: rule, terms: active, within: window)
            .filter { $0.state == .planned }.map(\.dueDate)
    }

    /// The access interval of a kind that contains a day.
    public func access(_ kind: ServiceIntervalKind, on day: FinancialDate) -> ServiceInterval? {
        access.first { $0.kind == kind && $0.metadata.state.hasFinancialEffect && $0.dates.contains(day) }
    }

    /// Active, with a priced term on or after the day: the subscription can still charge.
    public func isLive(on day: FinancialDate) -> Bool {
        subscription.metadata.state.isActive
            && terms.contains { $0.metadata.state.hasFinancialEffect && $0.effective.end >= day }
    }
}
