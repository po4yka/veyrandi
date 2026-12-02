public import Foundation
public import VeyrandiCore

public struct NativeLifeTables: Sendable {
    public let version: String
    public let referenceYear: Int
    public let terms: LifeTableTerms
    public let tables: [LifeTable]

    public init(version: String, referenceYear: Int, terms: LifeTableTerms, tables: [LifeTable]) {
        self.version = version
        self.referenceYear = referenceYear
        self.terms = terms
        self.tables = tables
    }

    public init(data: Data) throws {
        let document = try JSONDecoder().decode(LifeTableDocument.self, from: data)
        let terms = try LifeTableTerms(
            source: document.source, sourceURL: document.sourceURL, terms: document.terms,
            termsURL: document.termsURL, termsRead: document.termsRead)
        var tables: [LifeTable] = []
        for (country, entry) in document.countries.sorted(by: { $0.key < $1.key }) {
            let choices: [(LifeTableChoice, LifeTableValues?)] = [
                (.female, entry.female), (.male, entry.male), (.combined, entry.combined),
            ]
            for (choice, table) in choices {
                guard let table else { continue }
                do {
                    tables.append(
                        try LifeTable(
                            country: country, choice: choice, version: document.version,
                            referenceYear: document.referenceYear,
                            probabilities: table.probabilities.map { Double($0) / Double(document.scale) },
                            openRate: table.rate,
                            isModelEstimate: entry.modelEstimate, terms: terms))
                } catch {
                    NativeFailureLog.record("life table load", error)
                }
            }
        }
        self.init(version: document.version, referenceYear: document.referenceYear, terms: terms, tables: tables)
    }

    public static func bundled() throws -> NativeLifeTables {
        guard let url = Bundle.module.url(forResource: "LifeTables", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try NativeLifeTables(data: Data(contentsOf: url))
    }

    public var countries: Set<String> { Set(tables.map(\.country)) }
}

private struct LifeTableDocument: Decodable {
    let version: String
    let scale: Int
    let source: String
    let sourceURL: String
    let referenceYear: Int
    let terms: String
    let termsURL: String
    let termsRead: String
    let countries: [String: LifeTableCountry]
}

private struct LifeTableCountry: Decodable {
    let modelEstimate: Bool
    let female: LifeTableValues?
    let male: LifeTableValues?
    let combined: LifeTableValues?
}

private struct LifeTableValues: Decodable {
    let probabilities: [Int]
    let rate: Double?

    private enum CodingKeys: String, CodingKey {
        case probabilities = "q"
        case rate
    }
}
