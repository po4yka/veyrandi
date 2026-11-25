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

    public static func yearlyFactor(
        _ schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay, anchor: FinancialDate? = nil
    ) throws -> ExactRational {
        try monthlyFactor(schedule, missingDay: missingDay, anchor: anchor)
            .multiplied(by: ExactRational(ExactDecimal("12")))
    }

    public static func monthly(
        _ charge: Money, schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay,
        anchor: FinancialDate? = nil
    ) throws -> Money {
        try scaled(charge, by: monthlyFactor(schedule, missingDay: missingDay, anchor: anchor))
    }

    public static func yearly(
        _ charge: Money, schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay,
        anchor: FinancialDate? = nil
    ) throws -> Money {
        try scaled(charge, by: yearlyFactor(schedule, missingDay: missingDay, anchor: anchor))
    }

    static func monthlySlots(day: Int, missingDay: MissingDayPolicy) -> Int {
        guard missingDay == .skip else { return 4800 }
        switch day {
        case ...28: return 4800
        case 29: return 4800 - 303
        case 30: return 4800 - 400
        default: return 400 * 7
        }
    }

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
    public func terms(on day: FinancialDate) -> SubscriptionTerms? {
        terms.last { $0.metadata.state.hasFinancialEffect && $0.effective.contains(day) }
    }

    public func recurrence(on day: FinancialDate) -> AnchoredRecurrenceTerms? {
        recurrences.last { $0.terms.metadata.state.hasFinancialEffect && $0.terms.effective.contains(day) }
    }

    public func chargeDates(in window: FinancialDateRange) throws -> [FinancialDate] {
        guard subscription.metadata.state.isActive else { return [] }
        let active = recurrences.filter { $0.terms.metadata.state.hasFinancialEffect }
        guard !active.isEmpty else { return [] }
        return try ObligationCalendar.expand(rule: rule, terms: active, within: window)
            .filter { $0.state == .planned }.map(\.dueDate)
    }

    public func access(_ kind: ServiceIntervalKind, on day: FinancialDate) -> ServiceInterval? {
        access.first { $0.kind == kind && $0.metadata.state.hasFinancialEffect && $0.dates.contains(day) }
    }

    public func isLive(on day: FinancialDate) -> Bool {
        subscription.metadata.state.isActive
            && terms.contains { $0.metadata.state.hasFinancialEffect && $0.effective.end >= day }
    }
}
