/// Civil days use the proleptic Gregorian leap-year rule, without a timezone or calendar cutover.
enum GregorianDay {
    static func isLeap(_ year: Int) -> Bool { year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) }

    static func monthLength(year: Int, month: Int) -> Int {
        let lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        return month == 2 && isLeap(year) ? 29 : lengths[month - 1]
    }

    static func yearStart(_ year: Int) -> Int {
        let preceding = year - 1
        return preceding * 365 + preceding / 4 - preceding / 100 + preceding / 400
    }

    static func index(_ date: FinancialDate) -> Int {
        let starts = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
        let leapDay = date.month > 2 && isLeap(date.year) ? 1 : 0
        return yearStart(date.year) + starts[date.month - 1] + leapDay + date.day - 1
    }

    static func date(at index: Int) throws -> FinancialDate {
        guard index >= 0, index < yearStart(10000) else {
            throw DomainValidationError.outOfRange("financial day")
        }
        var lower = 1
        var upper = 10000
        while lower + 1 < upper {
            let middle = (lower + upper) / 2
            if yearStart(middle) <= index { lower = middle } else { upper = middle }
        }
        var remaining = index - yearStart(lower)
        var month = 1
        while remaining >= monthLength(year: lower, month: month) {
            remaining -= monthLength(year: lower, month: month)
            month += 1
        }
        return try FinancialDate(year: lower, month: month, day: remaining + 1)
    }
}
