public import Foundation
public import VeyrandiCore

public struct NativeHealthyYears: Sendable {
    public let version: String
    public let year: Int
    public let terms: LifeTableTerms
    public let tables: [HealthyYearsTable]
    public let published: [HealthyYearsTable: [Int: Double]]

    public init(data: Data) throws {
        let document = try JSONDecoder().decode(HealthyYearsDocument.self, from: data)
        let terms = try LifeTableTerms(
            source: document.source, sourceURL: document.sourceURL, terms: document.terms,
            termsURL: document.termsURL, termsRead: document.termsRead)
        var tables: [HealthyYearsTable] = []
        var published: [HealthyYearsTable: [Int: Double]] = [:]
        for (country, entry) in document.countries.sorted(by: { $0.key < $1.key }) {
            for (name, values) in entry.sorted(by: { $0.key < $1.key }) {
                guard let choice = LifeTableChoice(rawValue: name) else { continue }
                do {
                    let table = try HealthyYearsTable(
                        country: country, choice: choice, year: document.year, bandStarts: document.bands,
                        prevalence: values.prevalence.map { $0 / 100 }, terms: terms)
                    tables.append(table)
                    published[table] = Dictionary(
                        uniqueKeysWithValues: values.published.compactMap { key, value in Int(key).map { ($0, value) } }
                    )
                } catch {
                    NativeFailureLog.record("healthy years load", error)
                }
            }
        }
        version = document.version
        year = document.year
        self.terms = terms
        self.tables = tables
        self.published = published
    }

    public static func bundled() throws -> NativeHealthyYears {
        guard let url = Bundle.module.url(forResource: "HealthyYears", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try NativeHealthyYears(data: Data(contentsOf: url))
    }
}

private struct HealthyYearsDocument: Decodable {
    let version: String
    let year: Int
    let source: String
    let sourceURL: String
    let terms: String
    let termsURL: String
    let termsRead: String
    let bands: [Int]
    let countries: [String: [String: HealthyYearsValues]]
}

private struct HealthyYearsValues: Decodable {
    let prevalence: [Double]
    let published: [String: Double]
}
