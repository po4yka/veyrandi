import Foundation

/// Resolves local wall-clock times of one terms entry. It validates the zone once.
///
/// The local day comes from the proleptic Gregorian day index, so the result does not depend on the 1582
/// calendar cutover of Foundation's `Calendar`. The zone offset comes from `TimeZone.secondsFromGMT(for:)`,
/// which also reports offsets with seconds, such as the local mean time of historical zones.
struct ClockResolver {
    /// Days from 0001-01-01 to 1970-01-01 in the proleptic Gregorian calendar.
    private static let unixEpochDayIndex = 719_162
    private static let secondsPerDay = 86_400

    private let hour: Int?
    private let minute: Int?
    private let zone: TimeZone?

    init(_ clock: ScheduleClock) throws {
        hour = clock.hour
        minute = clock.minute
        if clock.hour == nil {
            zone = nil
        } else {
            guard let zone = DomainTimeZone.zone(for: clock.timeZoneIdentifier) else {
                throw DomainValidationError.invalidValue("calendar timezone")
            }
            self.zone = zone
        }
    }

    /// A repeated local time selects the earlier instant. A missing local time moves to the first valid instant.
    func resolve(day: FinancialDate) throws -> (Date?, CalendarClockAdjustment) {
        guard let hour, let minute, let zone else { return (nil, .none) }
        let days = GregorianDay.index(day) - Self.unixEpochDayIndex
        let local = days * Self.secondsPerDay + hour * 3600 + minute * 60
        let before = offset(zone, at: local - Self.secondsPerDay)
        let after = offset(zone, at: local + Self.secondsPerDay)
        let valid = Set([before, after]).map { local - $0 }.filter { offset(zone, at: $0) == local - $0 }.sorted()
        if let first = valid.first {
            return (Date(timeIntervalSince1970: TimeInterval(first)), valid.count > 1 ? .repeatedTime : .none)
        }
        guard before != after else { throw DomainValidationError.invalidValue("calendar local time") }
        var lower = local - Self.secondsPerDay
        var upper = local + Self.secondsPerDay
        while upper - lower > 1 {
            let middle = lower + (upper - lower) / 2
            if offset(zone, at: middle) == before { lower = middle } else { upper = middle }
        }
        return (Date(timeIntervalSince1970: TimeInterval(upper)), .missingTime)
    }

    private func offset(_ zone: TimeZone, at instant: Int) -> Int {
        zone.secondsFromGMT(for: Date(timeIntervalSince1970: TimeInterval(instant)))
    }
}
