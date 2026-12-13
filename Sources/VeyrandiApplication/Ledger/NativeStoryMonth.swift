public import Foundation
public import VeyrandiCore

public struct NativeStoryMonth: Hashable, Codable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) throws {
        _ = try FinancialDate(year: year, month: month, day: 1)
        self.year = year
        self.month = month
    }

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
            while day > 28, (FinancialDate(checkedYear: year, month: month, day: day)) == nil { day -= 1 }
            return try FinancialDate(year: year, month: month, day: day)
        }
    }

    public var period: FinancialDateRange {
        get throws { try FinancialDateRange(start: first, end: last) }
    }

    public func previous() throws -> NativeStoryMonth {
        try NativeStoryMonth(containing: first.adding(days: -1))
    }

    public func next() throws -> NativeStoryMonth {
        try NativeStoryMonth(containing: last.adding(days: 1))
    }

    public func isComplete(today: FinancialDate) throws -> Bool {
        try last < today
    }

    public func coveredPeriod(today: FinancialDate) throws -> FinancialDateRange {
        let end = try min(last, today)
        return try FinancialDateRange(start: first, end: max(first, end))
    }

    public func displayDate(in zone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: 1, hour: 12))
    }
}

extension NativeStoryMonth {
    public static func financialDay(of instant: Date, in zone: TimeZone) -> FinancialDate? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: day)
    }

    public static func weekday(of day: FinancialDate) -> Int {
        guard let monday = FinancialDate(checkedYear: 1970, month: 1, day: 5) else { return 1 }
        let fromMonday = (monday.days(to: day) % 7 + 7) % 7
        return (fromMonday + 1) % 7 + 1
    }
}
