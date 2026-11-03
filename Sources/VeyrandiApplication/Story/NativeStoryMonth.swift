public import Foundation
public import VeyrandiCore

/// One calendar month that a story or the calendar page shows, with helpers that use only financial dates.
public struct NativeStoryMonth: Hashable, Codable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) throws {
        _ = try FinancialDate(year: year, month: month, day: 1)
        self.year = year
        self.month = month
    }

    /// The month that holds the day.
    public init(containing day: FinancialDate) {
        year = day.year
        month = day.month
    }

    public var first: FinancialDate {
        get throws { try FinancialDate(year: year, month: month, day: 1) }
    }

    public var last: FinancialDate {
        get throws {
            var day = 31
            while day > 28, (try? FinancialDate(year: year, month: month, day: day)) == nil { day -= 1 }
            return try FinancialDate(year: year, month: month, day: day)
        }
    }

    /// The full month, from the first day to the last day.
    public var period: FinancialDateRange {
        get throws { try FinancialDateRange(start: first, end: last) }
    }

    /// The month before this one.
    public func previous() throws -> NativeStoryMonth {
        try NativeStoryMonth(containing: first.adding(days: -1))
    }

    /// The month after this one.
    public func next() throws -> NativeStoryMonth {
        try NativeStoryMonth(containing: last.adding(days: 1))
    }

    /// True when the last day of the month is before `today`. Only a complete month has a final story.
    public func isComplete(today: FinancialDate) throws -> Bool {
        try last < today
    }

    /// The days that the report of the month covers: the whole month, or the month to `today`.
    public func coveredPeriod(today: FinancialDate) throws -> FinancialDateRange {
        let end = try min(last, today)
        return try FinancialDateRange(start: first, end: max(first, end))
    }

    /// A date in the first day of the month for month names. It uses the Gregorian calendar of the given zone.
    public func displayDate(in zone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: 1, hour: 12))
    }
}

extension NativeStoryMonth {
    /// The financial day of an instant in a time zone. A financial date is a calendar day of the person's zone,
    /// not of UTC.
    public static func financialDay(of instant: Date, in zone: TimeZone) -> FinancialDate? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return try? FinancialDate(year: year, month: month, day: day)
    }

    /// The weekday of a financial day, with 1 for Sunday and 7 for Saturday, as `Calendar` counts.
    public static func weekday(of day: FinancialDate) -> Int {
        guard let monday = try? FinancialDate(year: 1970, month: 1, day: 5) else { return 1 }
        let fromMonday = (monday.days(to: day) % 7 + 7) % 7
        return (fromMonday + 1) % 7 + 1
    }
}
