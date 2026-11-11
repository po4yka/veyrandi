public import VeyrandiCore

/// The month stepper of the date filter: from any range to the whole month before or after the month of its start.
public enum NativeMonthStep {
    public static func step(_ range: FinancialDateRange, by months: Int) throws -> FinancialDateRange {
        let index = range.start.year * 12 + (range.start.month - 1) + months
        let year = index / 12, month = index % 12 + 1
        return try FinancialDateRange(
            start: FinancialDate(year: year, month: month, day: 1),
            end: FinancialDate(year: year, month: month, day: lastDay(year: year, month: month)))
    }

    public static func isWholeMonth(_ range: FinancialDateRange) -> Bool {
        range.start.day == 1 && range.end.year == range.start.year && range.end.month == range.start.month
            && range.end.day == lastDay(year: range.start.year, month: range.start.month)
    }

    static func lastDay(year: Int, month: Int) -> Int {
        switch month {
        case 2: year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }
}
