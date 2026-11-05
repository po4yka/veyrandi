public import Foundation

/// The location and encoding of the snapshot file in the shared App Group container.
public enum SystemSurfaceSnapshotFile {
    public static let appGroup = "group.dev.po4yka.veyrandi"

    /// The snapshot file inside a container. The host app is the only writer.
    public static func url(in container: URL) -> URL {
        container.appendingPathComponent("SystemSurfaces", isDirectory: true)
            .appendingPathComponent("snapshot.json", isDirectory: false)
    }

    public static func encode(_ snapshot: SystemSurfaceSnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(snapshot)
    }

    public static func decode(_ data: Data) throws -> SystemSurfaceSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(SystemSurfaceSnapshot.self, from: data)
    }
}

/// The content state of the trip Live Activity, already projected for privacy before the app submits it.
public struct SystemSurfaceTripActivityContent: Hashable, Sendable, Codable {
    public enum Disclosure: String, Hashable, Sendable, Codable {
        /// The name and the amounts are shown.
        case shown
        /// Hidden mode: the title is "Trip" and the caption is "Amounts are hidden".
        case hidden
        /// No Lock Screen permission: the title is "Trip" and the caption is "Open to view".
        case generic
    }

    /// The trip name, or nil when the disclosure is not `shown`.
    public let name: String?
    /// The day of the trip, from 1.
    public let day: Int
    public let dayCount: Int
    /// The trip currency, for the mask when the amounts are removed.
    public let currency: String
    public let spent: SystemSurfaceAmount?
    public let planned: SystemSurfaceAmount?
    public let disclosure: Disclosure
    /// The palette of the app, for the cover tile. It discloses nothing.
    public let palette: NativePalette
    public let updatedAt: Date

    public init(
        name: String?, day: Int, dayCount: Int, currency: String, spent: SystemSurfaceAmount?,
        planned: SystemSurfaceAmount?, disclosure: Disclosure, palette: NativePalette = .slate, updatedAt: Date
    ) {
        self.name = name; self.day = day; self.dayCount = dayCount; self.currency = currency
        self.spent = spent; self.planned = planned
        self.disclosure = disclosure; self.palette = palette; self.updatedAt = updatedAt
    }
}
