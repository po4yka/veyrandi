public import Foundation

public enum DomainTimeZone {
    private static let known = Set(TimeZone.knownTimeZoneIdentifiers).union(["UTC"])

    public static func zone(for identifier: String) -> TimeZone? {
        known.contains(identifier) ? TimeZone(identifier: identifier) : nil
    }

    public static func day(of instant: Date, in identifier: String) throws -> FinancialDate? {
        guard instant.timeIntervalSinceReferenceDate.isFinite, let zone = zone(for: identifier) else { return nil }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return try FinancialDate(year: year, month: month, day: day)
    }
}
