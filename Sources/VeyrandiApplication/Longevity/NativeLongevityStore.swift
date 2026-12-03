public import Foundation
public import VeyrandiCore

public struct NativeLongevityRecord: Codable, Hashable, Sendable {
    public struct Profile: Codable, Hashable, Sendable {
        public var country: String
        public var birthYear: Int
        public var choice: String
        public var levels: [String: String]

        public init(country: String, birthYear: Int, choice: LifeTableChoice, levels: [String: String] = [:]) {
            self.country = country
            self.birthYear = birthYear
            self.choice = choice.rawValue
            self.levels = levels
        }
    }

    public struct Count: Codable, Hashable, Sendable {
        public var days: Int
        public var year: Int
        public var month: Int
        public var day: Int
        public var zone: String
        public var version: String
        public var lowYears: Int
        public var medianYears: Int
        public var highYears: Int
    }

    public var profile: Profile?
    public var count: Count?
    public var showsCount = true
    public var offerAnswered = false
    public var overviewOffered = false
    public var widget = false
    public var reminder: SystemSurfaceLifeTimeSource.Schedule?

    public init() {}
}

public struct NativeLongevityStore: Sendable {
    public let url: URL
    public init(url: URL) { self.url = url }

    public func load() throws -> NativeLongevityRecord {
        guard FileManager.default.fileExists(atPath: url.path) else { return NativeLongevityRecord() }
        return try JSONDecoder().decode(NativeLongevityRecord.self, from: Data(contentsOf: url))
    }

    public func save(_ record: NativeLongevityRecord) throws {
        var folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try JSONEncoder().encode(record).write(to: url, options: [.atomic, .completeFileProtection])
    }

    public static func standard(namespace: UUID? = nil) -> NativeLongevityStore? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map {
            let root = $0.appending(path: "Longevity")
            let folder = namespace.map { root.appending(path: $0.uuidString) } ?? root
            return NativeLongevityStore(url: folder.appending(path: "profile.json"))
        }
    }
}
