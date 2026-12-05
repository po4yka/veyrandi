public import Foundation
public import VeyrandiCore

public struct NativeLongevityRecord: Codable, Hashable, Sendable {
    public struct Profile: Codable, Hashable, Sendable {
        public var country: String
        public var birthYear: Int
        public var choice: String
        public var source: String
        public var basis: String
        public var levels: [String: String]

        public init(
            country: String, birthYear: Int, choice: LifeTableChoice, source: LifeTableSource = .unitedNations,
            basis: LifeTableBasis = .period, levels: [String: String] = [:]
        ) {
            self.country = country
            self.birthYear = birthYear
            self.choice = choice.rawValue
            self.source = source.rawValue
            self.basis = basis.rawValue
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
    public var base = LifeTimeBase.allHours.rawValue
    public var showsCount = true
    public var offerAnswered = false
    public var overviewOffered = false
    public var widget = false
    public var reminder: SystemSurfaceLifeTimeSource.Schedule?

    public init() {}
}

public struct NativeLifeTableSnapshot: Codable, Hashable, Sendable {
    public var retrieved: FinancialDate
    public var response: Data

    public init(retrieved: FinancialDate, response: Data) {
        self.retrieved = retrieved
        self.response = response
    }
}

public struct NativeLongevityStore: Sendable {
    public let url: URL
    public init(url: URL) { self.url = url }

    public func load() throws -> NativeLongevityRecord {
        guard FileManager.default.fileExists(atPath: url.path) else { return NativeLongevityRecord() }
        return try JSONDecoder().decode(NativeLongevityRecord.self, from: Data(contentsOf: url))
    }

    public func save(_ record: NativeLongevityRecord) throws {
        try write(JSONEncoder().encode(record), to: url)
    }

    public var snapshotURL: URL { url.deletingLastPathComponent().appending(path: "eurostat.json") }

    public func loadSnapshot() throws -> NativeLifeTableSnapshot? {
        guard FileManager.default.fileExists(atPath: snapshotURL.path) else { return nil }
        return try JSONDecoder().decode(NativeLifeTableSnapshot.self, from: Data(contentsOf: snapshotURL))
    }

    public func saveSnapshot(_ snapshot: NativeLifeTableSnapshot) throws {
        try write(JSONEncoder().encode(snapshot), to: snapshotURL)
    }

    private func write(_ data: Data, to file: URL) throws {
        var folder = file.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try data.write(to: file, options: [.atomic, .completeFileProtection])
    }

    public static func standard(namespace: UUID? = nil) -> NativeLongevityStore? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map {
            let root = $0.appending(path: "Longevity")
            let folder = namespace.map { root.appending(path: $0.uuidString) } ?? root
            return NativeLongevityStore(url: folder.appending(path: "profile.json"))
        }
    }
}
