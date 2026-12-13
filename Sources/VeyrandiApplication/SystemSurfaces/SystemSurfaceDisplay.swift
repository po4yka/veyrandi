public import Foundation
public import VeyrandiCore

public enum SystemSurfaceDisclosure: Hashable, Sendable {
    case locked
    case hidden
    case shown
}

public enum SystemSurfaceDisplay {
    public static func disclosure(_ snapshot: SystemSurfaceSnapshot) -> SystemSurfaceDisclosure {
        if case .locked = snapshot.state { return .locked }
        return snapshot.amountsHidden ? .hidden : .shown
    }

    public static func revokesSnapshot(appLocked: Bool, wasHidden: Bool, isHidden: Bool) -> Bool {
        appLocked || (isHidden && !wasHidden)
    }

    public static func isStale(_ snapshot: SystemSurfaceSnapshot, on day: FinancialDate) -> Bool {
        day > snapshot.day
    }

    public static func daysLeft(in period: FinancialDateRange, on day: FinancialDate) -> Int {
        max(0, day.days(to: period.end))
    }

    public enum TripPhase: Hashable, Sendable {
        case upcoming(daysToStart: Int)
        case inProgress(day: Int, dayCount: Int)
        case ended
    }

    public static func tripPhase(_ dates: FinancialDateRange, on day: FinancialDate) -> TripPhase {
        if day < dates.start { return .upcoming(daysToStart: day.days(to: dates.start)) }
        if dates.contains(day) {
            return .inProgress(day: dates.start.days(to: day) + 1, dayCount: dates.start.days(to: dates.end) + 1)
        }
        return .ended
    }

    public static func financialDay(_ date: Date, timeZone: TimeZone) -> FinancialDate? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: day)
    }

    public static func items(_ upcoming: SystemSurfaceUpcoming, on day: FinancialDate) -> [SystemSurfaceUpcoming.Item] {
        upcoming.items.filter { day <= $0.date && $0.date <= upcoming.horizonEnd }
    }

    public static func itemsThisWeek(
        _ upcoming: SystemSurfaceUpcoming, on day: FinancialDate, firstWeekday: Int
    ) -> [SystemSurfaceUpcoming.Item]? {
        let end: FinancialDate
        do {
            end = try weekStart(of: day, firstWeekday: firstWeekday).adding(days: 6)
        } catch {
            NativeFailureLog.record("system surface week range", error)
            return nil
        }
        guard upcoming.horizonEnd >= end else { return nil }
        return items(upcoming, on: day).filter { $0.date <= end }
    }

    static func weekStart(of day: FinancialDate, firstWeekday: Int) throws -> FinancialDate {
        guard (1...7).contains(firstWeekday) else { throw DomainValidationError.invalidValue("first weekday") }
        let sunday = try FinancialDate(year: 1970, month: 1, day: 4)
        let weekday = (sunday.days(to: day) % 7 + 7) % 7 + 1
        return try day.adding(days: -((weekday - firstWeekday + 7) % 7))
    }
}
