/// Normalized subscription cost: a charge times the number of charges in an average month. The month is the mean
/// Gregorian month of 146097 / 4800 days. With `.skip`, a month or year too short for the day has no charge, so the
/// average counts only the slots that the 400-year Gregorian cycle keeps. A schedule of every N months or years
/// visits only the months or years on its stride from the anchor, so the anchor selects the slots that count.
/// Without an anchor the average is over all months or years.
public enum SubscriptionNormalization {
    public static func monthlyFactor(
        _ schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay, anchor: FinancialDate? = nil
    ) throws -> ExactRational {
        let interval: Int
        let daysPerMonth = try ExactRational(numerator: ExactDecimal("146097"), denominator: ExactDecimal("4800"))
        switch schedule {
        case .monthly(let every, let day):
            if let anchor, missingDay == .skip, day > 28 {
                return try strideMean(every: every, period: 4800, start: (anchor.year - 1) * 12 + anchor.month - 1) {
                    day <= GregorianDay.monthLength(year: $0 / 12 + 1, month: $0 % 12 + 1)
                }
            }
            return try kept(monthlySlots(day: day, missingDay: missingDay), of: 4800)
                .divided(by: ExactRational(ExactDecimal(String(every))))
        case .yearly(let every, let month, let day):
            let leapDay = missingDay == .skip && month == 2 && day == 29
            if let anchor, leapDay {
                return try strideMean(every: every, period: 400, start: anchor.year - 1) {
                    GregorianDay.monthLength(year: $0 + 1, month: 2) == 29
                }.divided(by: ExactRational(ExactDecimal("12")))
            }
            let years = leapDay ? 97 : 400
            return try kept(years, of: 400).divided(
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
    public static func yearlyFactor(
        _ schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay, anchor: FinancialDate? = nil
    ) throws -> ExactRational {
        try monthlyFactor(schedule, missingDay: missingDay, anchor: anchor)
            .multiplied(by: ExactRational(ExactDecimal("12")))
    }

    /// A charge as a monthly amount, rounded half-even to the minor units of its currency.
    public static func monthly(
        _ charge: Money, schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay,
        anchor: FinancialDate? = nil
    ) throws -> Money {
        try scaled(charge, by: monthlyFactor(schedule, missingDay: missingDay, anchor: anchor))
    }

    /// A charge as a yearly amount, rounded half-even to the minor units of its currency.
    public static func yearly(
        _ charge: Money, schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay,
        anchor: FinancialDate? = nil
    ) throws -> Money {
        try scaled(charge, by: yearlyFactor(schedule, missingDay: missingDay, anchor: anchor))
    }

    /// The months of the 4800 in a 400-year cycle that have a charge on `day`: all of them unless short months skip.
    static func monthlySlots(day: Int, missingDay: MissingDayPolicy) -> Int {
        guard missingDay == .skip else { return 4800 }
        switch day {
        case ...28: return 4800
        case 29: return 4800 - 303  // Every February except the 97 leap ones.
        case 30: return 4800 - 400  // Every February.
        default: return 400 * 7  // Only the seven months of 31 days.
        }
    }

    /// The kept slots per unit of a stride of `every` units from `start`, over one full cycle of the Gregorian
    /// `period` (4800 months or 400 years). The cycle has at most `period` slots.
    private static func strideMean(
        every: Int, period: Int, start: Int, keeps: (Int) -> Bool
    ) throws -> ExactRational {
        var divisor = every
        var remainder = period
        while remainder != 0 { (divisor, remainder) = (remainder, divisor % remainder) }
        let slots = period / divisor
        let step = every % period
        var index = start % period
        var count = 0
        for _ in 0..<slots {
            if keeps(index) { count += 1 }
            index = (index + step) % period
        }
        return try kept(count, of: slots).divided(by: ExactRational(ExactDecimal(String(every))))
    }

    private static func kept(_ slots: Int, of total: Int) throws -> ExactRational {
        try ExactRational(
            numerator: ExactDecimal(integer: Int64(slots)), denominator: ExactDecimal(integer: Int64(total)))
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
