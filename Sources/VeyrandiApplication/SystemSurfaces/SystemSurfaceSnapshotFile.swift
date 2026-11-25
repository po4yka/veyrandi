public import Foundation

public enum SystemSurfaceSnapshotFile {
    public static let appGroup = "group.dev.po4yka.veyrandi"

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

public struct SystemSurfaceTripActivityContent: Hashable, Sendable, Codable {
    public let day: Int
    public let dayCount: Int
    public let palette: NativePalette
    public let updatedAt: Date

    public init(day: Int, dayCount: Int, palette: NativePalette, updatedAt: Date) {
        self.day = day; self.dayCount = dayCount; self.palette = palette; self.updatedAt = updatedAt
    }
}
