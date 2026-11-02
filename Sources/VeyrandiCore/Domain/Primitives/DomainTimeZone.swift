public import Foundation

/// The one check for a stored time zone identifier.
///
/// `TimeZone(identifier:)` alone also resolves legacy abbreviations such as EST, PST or IST, which name different
/// offsets in different places. A stored zone must be a canonical identifier. Foundation omits UTC from its known
/// list, so it is added.
public enum DomainTimeZone {
    private static let known = Set(TimeZone.knownTimeZoneIdentifiers).union(["UTC"])

    /// Returns the zone, or nothing when the identifier is not canonical.
    public static func zone(for identifier: String) -> TimeZone? {
        known.contains(identifier) ? TimeZone(identifier: identifier) : nil
    }

    /// The local financial day of an instant, or nothing when the zone is not canonical or the instant is not finite.
    public static func day(of instant: Date, in identifier: String) throws -> FinancialDate? {
        guard instant.timeIntervalSinceReferenceDate.isFinite, let zone = zone(for: identifier) else { return nil }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return try FinancialDate(year: year, month: month, day: day)
    }
}
