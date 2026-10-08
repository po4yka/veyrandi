import Foundation

/// The one check for a stored time zone identifier.
///
/// `TimeZone(identifier:)` alone also resolves legacy abbreviations such as EST, PST or IST, which name different
/// offsets in different places. A stored zone must be a canonical identifier. Foundation omits UTC from its known
/// list, so it is added.
internal enum DomainTimeZone {
    private static let known = Set(TimeZone.knownTimeZoneIdentifiers).union(["UTC"])

    /// Returns the zone, or nothing when the identifier is not canonical.
    static func zone(for identifier: String) -> TimeZone? {
        known.contains(identifier) ? TimeZone(identifier: identifier) : nil
    }
}
