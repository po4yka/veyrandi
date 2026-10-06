enum DepositCapitalization {
    static func matches(
        _ date: FinancialDate, anchor: FinancialDate,
        schedule: RecurrenceSchedule
    ) throws -> Bool {
        guard date > anchor else { return false }
        let elapsed = anchor.days(to: date)
        switch schedule {
        case .daily(let every), .interval(let every): return elapsed % every == 0
        case .weekly(let every, let weekdays):
            let origin = try FinancialDate(year: 1, month: 1, day: 1)
            let weekday = origin.days(to: date) % 7 + 1
            let anchorWeek = origin.days(to: anchor) / 7
            let dateWeek = origin.days(to: date) / 7
            return (dateWeek - anchorWeek) % every == 0 && weekdays.contains(weekday)
        case .monthly(let every, let day):
            let months = (date.year - anchor.year) * 12 + date.month - anchor.month
            return months % every == 0 && isDay(date, desired: day)
        case .yearly(let every, let month, let day):
            return (date.year - anchor.year) % every == 0 && date.month == month && isDay(date, desired: day)
        }
    }

    private static func isDay(_ date: FinancialDate, desired: Int) -> Bool {
        date.day == desired || (date.day < desired && CapitalArithmetic.monthEnd(date))
    }
}
