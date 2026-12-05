public import Foundation
public import VeyrandiCore

public struct NativeTimeUse: Sendable {
    public let source: String
    public let termsRead: String
    public let tables: [TimeUseTable]

    public init(data: Data) throws {
        let document = try JSONDecoder().decode(TimeUseDocument.self, from: data)
        var tables: [TimeUseTable] = []
        for entry in document.entries {
            guard let choice = LifeTableChoice(rawValue: entry.sex) else { continue }
            do {
                tables.append(
                    try TimeUseTable(
                        country: entry.country, choice: choice, source: entry.source, wave: entry.wave,
                        dataset: entry.dataset, count: entry.count,
                        bands: entry.bands.map {
                            try TimeUseBand(
                                from: $0.from, sleepMinutes: $0.sleepMinutes, leisureMinutes: $0.leisureMinutes)
                        }))
            } catch {
                NativeFailureLog.record("time use load", error)
            }
        }
        source = document.source
        termsRead = document.termsRead
        self.tables = tables
    }

    public static func bundled() throws -> NativeTimeUse {
        guard let url = Bundle.module.url(forResource: "TimeUse", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try NativeTimeUse(data: Data(contentsOf: url))
    }
}

private struct TimeUseDocument: Decodable {
    let source: String
    let termsRead: String
    let entries: [TimeUseEntry]
}

private struct TimeUseEntry: Decodable {
    let country: String
    let sex: String
    let source: String
    let wave: Int
    let dataset: String
    let count: Int?
    let bands: [TimeUseBandValues]
}

private struct TimeUseBandValues: Decodable {
    let from: Int
    let sleepMinutes: Int
    let leisureMinutes: Int
}
