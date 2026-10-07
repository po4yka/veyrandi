public enum BudgetCycle: Hashable, Sendable {
    case days(Int), weeks(Int), months(Int), years(Int)
}
public enum BudgetPeriodEngine {
    public static func periods(
        anchor: FinancialDate, cycle: BudgetCycle, within: FinancialDateRange,
        maximum: Int = 10000
    ) throws -> [FinancialDateRange] {
        guard maximum > 0, maximum <= 100000 else { throw DomainValidationError.outOfRange("budget period limit") }
        var results: [FinancialDateRange] = []
        var index = try initialIndex(anchor: anchor, cycle: cycle, date: within.start)
        while let start = try representableBoundary(anchor: anchor, cycle: cycle, index: index) {
            if start > within.end { break }
            let next = try representableBoundary(anchor: anchor, cycle: cycle, index: index + 1)
            let end = try next?.adding(days: -1) ?? FinancialDate(year: 9999, month: 12, day: 31)
            if end >= within.start {
                guard results.count < maximum else { throw DomainValidationError.outOfRange("budget period limit") }
                results.append(try FinancialDateRange(start: start, end: end))
            }
            if next == nil { break }
            index += 1
        }
        return results
    }
    static func initialIndex(anchor: FinancialDate, cycle: BudgetCycle, date: FinancialDate) throws -> Int {
        guard date > anchor else { return 0 }
        let count: Int
        let multiplier: Int
        let distance: Int
        switch cycle {
        case .days(let every):
            count = every
            multiplier = 1
            distance = anchor.days(to: date)
        case .weeks(let every):
            count = every
            multiplier = 7
            distance = anchor.days(to: date)
        case .months(let every):
            count = every
            multiplier = 1
            distance = (date.year - anchor.year) * 12 + date.month - anchor.month
        case .years(let every):
            count = every
            multiplier = 12
            distance = (date.year - anchor.year) * 12 + date.month - anchor.month
        }
        let (step, overflow) = count.multipliedReportingOverflow(by: multiplier)
        guard count > 0, !overflow else { throw DomainValidationError.outOfRange("budget cycle size") }
        let candidate = distance / step
        let start = try boundary(anchor: anchor, cycle: cycle, index: candidate)
        return start > date ? max(0, candidate - 1) : candidate
    }
    static func boundary(anchor: FinancialDate, cycle: BudgetCycle, index: Int) throws -> FinancialDate {
        guard let date = try representableBoundary(anchor: anchor, cycle: cycle, index: index) else {
            throw DomainValidationError.outOfRange("budget date")
        }
        return date
    }
    /// Returns nil when the boundary lies after 9999-12-31. A cycle size that overflows still throws.
    static func representableBoundary(anchor: FinancialDate, cycle: BudgetCycle, index: Int) throws -> FinancialDate? {
        let count: Int
        let multiplier: Int
        switch cycle {
        case .days(let value):
            count = value
            multiplier = 1
        case .weeks(let value):
            count = value
            multiplier = 7
        case .months(let value):
            count = value
            multiplier = 1
        case .years(let value):
            count = value
            multiplier = 12
        }
        guard count > 0 else { throw DomainValidationError.outOfRange("budget cycle") }
        let (step, overflow) = count.multipliedReportingOverflow(by: multiplier)
        let (offset, offsetOverflow) = step.multipliedReportingOverflow(by: index)
        guard !overflow, !offsetOverflow else { throw DomainValidationError.outOfRange("budget cycle size") }
        switch cycle {
        case .days, .weeks:
            let last = try FinancialDate(year: 9999, month: 12, day: 31)
            return offset > anchor.days(to: last) ? nil : try anchor.adding(days: offset)
        case .months, .years:
            let (monthIndex, monthOverflow) = ((anchor.year - 1) * 12 + anchor.month - 1).addingReportingOverflow(
                offset)
            guard !monthOverflow else { throw DomainValidationError.outOfRange("budget date") }
            guard monthIndex < 9999 * 12 else { return nil }
            let year = monthIndex / 12 + 1
            let month = monthIndex % 12 + 1
            return try FinancialDate(
                year: year, month: month,
                day: min(anchor.day, GregorianDay.monthLength(year: year, month: month)))
        }
    }
}
