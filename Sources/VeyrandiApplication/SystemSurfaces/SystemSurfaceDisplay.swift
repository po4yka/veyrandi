public import Foundation
public import VeyrandiCore

/// The kind of system surface that shows a snapshot. Lock Screen and StandBy can be seen without unlocking.
public enum SystemSurfaceAudience: Hashable, Sendable {
    case homeScreen, lockScreen, standBy, externalDisplay

    /// On iOS, an accented system widget is on Home or Today View. A full-color small widget with its
    /// background removed can be in CarPlay, so it cannot use the Lock Screen permission.
    public static func widget(accessory: Bool, small: Bool, showsBackground: Bool, accented: Bool, vibrant: Bool)
        -> Self
    {
        if accessory { return .lockScreen }
        if small, vibrant { return .standBy }
        if small, !showsBackground, !accented { return .externalDisplay }
        return .homeScreen
    }
}

/// What a surface may show of a snapshot, after the app lock, hidden mode, and the Lock Screen choice.
public enum SystemSurfaceDisclosure: Hashable, Sendable {
    /// The app lock is on: the name, the lock symbol, and Locked.
    case locked
    /// Hidden mode: names, dates, and counts with masked amounts.
    case hidden
    /// Days, counts, and dates only.
    case generic
    case shown
}

/// Pure display rules that widgets, the Live Activity, and intents share.
public enum SystemSurfaceDisplay {
    public static func disclosure(
        _ snapshot: SystemSurfaceSnapshot, audience: SystemSurfaceAudience
    ) -> SystemSurfaceDisclosure {
        if case .locked = snapshot.state { return .locked }
        return .generic
    }

    /// A timeline entry after the snapshot day shows the content as stale.
    public static func isStale(_ snapshot: SystemSurfaceSnapshot, on day: FinancialDate) -> Bool {
        day > snapshot.day
    }

    /// Whole days after `day` through the period end. Today does not count.
    public static func daysLeft(in period: FinancialDateRange, on day: FinancialDate) -> Int {
        max(0, day.days(to: period.end))
    }

    public enum TripPhase: Hashable, Sendable {
        case upcoming(daysToStart: Int)
        /// `day` starts at 1 on the first day of the trip.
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

    /// The gregorian day of `date` in `timeZone`. Timeline entries use it, not the device zone.
    public static func financialDay(_ date: Date, timeZone: TimeZone) -> FinancialDate? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return try? FinancialDate(year: year, month: month, day: day)
    }

    /// Items that are still ahead on `day` and inside the 14-day horizon of the snapshot.
    public static func items(_ upcoming: SystemSurfaceUpcoming, on day: FinancialDate) -> [SystemSurfaceUpcoming.Item] {
        upcoming.items.filter { day <= $0.date && $0.date <= upcoming.horizonEnd }
    }

    /// Items that are still ahead in the week that contains `day`. `firstWeekday` uses the `Calendar` convention:
    /// 1 is Sunday and 7 is Saturday.
    public static func itemsThisWeek(
        _ upcoming: SystemSurfaceUpcoming, on day: FinancialDate, firstWeekday: Int
    ) -> [SystemSurfaceUpcoming.Item] {
        guard let start = try? weekStart(of: day, firstWeekday: firstWeekday), let end = try? start.adding(days: 6)
        else { return [] }
        return items(upcoming, on: day).filter { $0.date <= end }
    }

    /// The first day of the week that contains `day`. `firstWeekday` uses the `Calendar` convention.
    static func weekStart(of day: FinancialDate, firstWeekday: Int) throws -> FinancialDate {
        guard (1...7).contains(firstWeekday) else { throw DomainValidationError.invalidValue("first weekday") }
        // 4 January 1970 is a Sunday, weekday 1.
        let sunday = try FinancialDate(year: 1970, month: 1, day: 4)
        let weekday = (sunday.days(to: day) % 7 + 7) % 7 + 1
        return try day.adding(days: -((weekday - firstWeekday + 7) % 7))
    }
}
