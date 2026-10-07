import Foundation

/// Resolves local wall-clock times of one terms entry. It validates the zone once.
struct ClockResolver {
    private let hour: Int?
    private let minute: Int?
    private let calendar: Calendar

    init(_ clock: ScheduleClock) throws {
        var calendar = Calendar(identifier: .gregorian)
        if clock.hour != nil {
            guard let zone = TimeZone(identifier: clock.timeZoneIdentifier) else {
                throw DomainValidationError.invalidValue("calendar timezone")
            }
            calendar.timeZone = zone
        }
        hour = clock.hour
        minute = clock.minute
        self.calendar = calendar
    }

    func resolve(day: FinancialDate) throws -> (Date?, CalendarClockAdjustment) {
        guard let hour, let minute else { return (nil, .none) }
        let requested = DateComponents(
            year: day.year, month: day.month, day: day.day, hour: hour, minute: minute, second: 0)
        let midnightComponents = DateComponents(year: day.year, month: day.month, day: day.day)
        guard let midnight = calendar.date(from: midnightComponents) else {
            throw DomainValidationError.invalidValue("calendar local day")
        }
        let localDay = calendar.dateComponents([.year, .month, .day], from: midnight)
        if localDay.year != day.year || localDay.month != day.month || localDay.day != day.day {
            return (calendar.startOfDay(for: midnight), .missingTime)
        }
        guard
            let first = calendar.nextDate(
                after: midnight.addingTimeInterval(-1), matching: requested,
                matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward)
        else { throw DomainValidationError.invalidValue("calendar local time") }
        let resolved = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: first)
        let sameDay = resolved.year == day.year && resolved.month == day.month && resolved.day == day.day
        let sameTime = resolved.hour == hour && resolved.minute == minute
        if !sameDay || !sameTime {
            return (first, .missingTime)
        }
        let last = calendar.nextDate(
            after: midnight.addingTimeInterval(-1), matching: requested,
            matchingPolicy: .nextTime, repeatedTimePolicy: .last, direction: .forward)
        return (first, last != first ? .repeatedTime : .none)
    }
}
