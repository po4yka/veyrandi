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

extension NativeLongevityRecord {
    var profileValue: LongevityProfile? {
        guard let stored = profile, let choice = LifeTableChoice(rawValue: stored.choice),
            let source = LifeTableSource(rawValue: stored.source), let basis = LifeTableBasis(rawValue: stored.basis)
        else { return nil }
        var levels: [LongevityFactor: String] = [:]
        for (name, level) in stored.levels {
            if let factor = LongevityFactor(rawValue: name) { levels[factor] = level }
        }
        return LongevityProfile(
            country: stored.country, birthYear: stored.birthYear, choice: choice, source: source, basis: basis,
            levels: levels)
    }
}

public struct NativeLifeTableSnapshot: Codable, Hashable, Sendable {
    public var retrieved: FinancialDate
    public var response: Data

    public init(retrieved: FinancialDate, response: Data) {
        self.retrieved = retrieved
        self.response = response
    }
}

public protocol NativePrivateDocuments: Sendable {
    var support: URL? { get }
    func read<Value: Decodable>(_ type: Value.Type, at url: URL) throws -> Value?
    func replace<Value: Codable & Equatable>(_ value: Value, expecting prior: Value?, at url: URL) throws
    func write<Value: Encodable>(_ value: Value, to url: URL) throws
}

public struct NativeLongevityStore: Sendable {
    public let url: URL
    private let documents: any NativePrivateDocuments
    private let decode: NativeEurostatRelease.Decoder

    public init(url: URL, documents: any NativePrivateDocuments, decode: @escaping NativeEurostatRelease.Decoder) {
        self.url = url
        self.documents = documents
        self.decode = decode
    }

    public func load() throws -> NativeLongevityRecord? {
        try documents.read(NativeLongevityRecord.self, at: url)
    }

    public func save(_ record: NativeLongevityRecord, replacing prior: NativeLongevityRecord?) throws {
        try documents.replace(record, expecting: prior, at: url)
    }

    private var snapshotURL: URL { url.deletingLastPathComponent().appending(path: "eurostat.json") }

    public func loadSnapshot() throws -> NativeLifeTableSnapshot? {
        try documents.read(NativeLifeTableSnapshot.self, at: snapshotURL)
    }

    func cachedRelease() throws -> NativeEurostatRelease? {
        guard let snapshot = try loadSnapshot() else { return nil }
        return try decode(snapshot.response, snapshot.retrieved)
    }

    public func saveSnapshot(_ snapshot: NativeLifeTableSnapshot) throws {
        try documents.write(snapshot, to: snapshotURL)
    }

    public static func standard(
        namespace: UUID? = nil, documents: any NativePrivateDocuments, decode: @escaping NativeEurostatRelease.Decoder
    ) -> NativeLongevityStore? {
        documents.support.map {
            let root = $0.appending(path: "Longevity")
            let folder = namespace.map { root.appending(path: $0.uuidString) } ?? root
            return NativeLongevityStore(
                url: folder.appending(path: "profile.json"), documents: documents, decode: decode)
        }
    }
}
