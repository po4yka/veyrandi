public import Foundation
public import VeyrandiCore

/// What a widget may show of a snapshot, after the app lock and hidden mode.
public enum SystemSurfaceDisclosure: Hashable, Sendable {
    /// The app lock is on: the name, the lock symbol, and Locked.
    case locked
    /// Hidden mode: names, dates, and counts with masked amounts.
    case hidden
    /// Amounts and names. The widget marks them privacy sensitive, so the system covers them on a locked device.
    case shown
}

/// Pure display rules that widgets, the Live Activity, and intents share.
public enum SystemSurfaceDisplay {
    /// The rule of a widget on the Home Screen, on the Lock Screen, in StandBy, and in CarPlay (owner decision
    /// 2026-11-22): the app lock, then hidden mode, then the amounts and names. The trip Live Activity does not use
    /// this rule; its content stays generic.
    public static func disclosure(_ snapshot: SystemSurfaceSnapshot) -> SystemSurfaceDisclosure {
        if case .locked = snapshot.state { return .locked }
        return snapshot.amountsHidden ? .hidden : .shown
    }

    /// True when the app must remove the snapshot and request a reload of the widget timelines before it writes
    /// the next snapshot: the app lock is on, or hidden mode came on. The system gives no confirmation of a reload,
    /// so an earlier render can stay until the next one (owner decision 2026-11-24).
    public static func revokesSnapshot(appLocked: Bool, wasHidden: Bool, isHidden: Bool) -> Bool {
        appLocked || (isHidden && !wasHidden)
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
