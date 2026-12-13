public import Foundation
public import VeyrandiCore

public struct NativeLifeTables: Sendable {
    public static let bundledDocuments = ["LifeTables", "LifeTablesONS", "LifeTablesNCHS"]

    public let tables: [LifeTable]

    public init(tables: [LifeTable]) {
        self.tables = tables
    }

    public init(data: Data) throws {
        let document = try JSONDecoder().decode(LifeTableDocument.self, from: data)
        guard let source = LifeTableSource(rawValue: document.id) else {
            throw DomainValidationError.invalidValue("known life table source required")
        }
        let terms = try LifeTableTerms(
            source: document.source, sourceURL: document.sourceURL, terms: document.terms,
            termsURL: document.termsURL, termsRead: document.termsRead)
        let scale = Double(document.scale)
        var tables: [LifeTable] = []
        for (country, entry) in document.countries.sorted(by: { $0.key < $1.key }) {
            let choices: [(LifeTableChoice, LifeTableValues?)] = [
                (.female, entry.female), (.male, entry.male), (.combined, entry.combined),
            ]
            for (choice, table) in choices {
                guard let table else { continue }
                let probabilities = table.probabilities.map { Double($0) / scale }
                func make(_ projection: LifeTableProjection?, version: String) throws -> LifeTable {
                    try LifeTable(
                        country: country, choice: choice, source: source, version: version,
                        referenceYear: document.referenceYear, probabilities: probabilities, openRate: table.rate,
                        isModelEstimate: entry.modelEstimate, terms: terms, projection: projection)
                }
                do {
                    tables.append(try make(nil, version: document.version))
                    if let projected = table.projection {
                        let projection = try LifeTableProjection(
                            years: projected.years,
                            probabilities: projected.probabilities.map { $0.map { Double($0) / scale } },
                            openRates: projected.rates)
                        tables.append(try make(projection, version: document.version + "-cohort"))
                    }
                } catch {
                    NativeFailureLog.record("life table load", error)
                }
            }
        }
        self.init(tables: tables)
    }

    public static func bundled(decoding decode: NativeEurostatRelease.Decoder) throws -> NativeLifeTables {
        var tables: [LifeTable] = []
        for name in bundledDocuments {
            tables += try NativeLifeTables(data: Data(contentsOf: try required(name))).tables
        }
        tables += try decode(Data(contentsOf: try required("LifeTablesEurostat")), nil)
            .tables
        return NativeLifeTables(tables: tables)
    }

    public static func resourceURL(_ name: String) -> URL? {
        Bundle.module.url(forResource: name, withExtension: "json")
    }

    private static func required(_ name: String) throws -> URL {
        guard let url = resourceURL(name) else { throw CocoaError(.fileNoSuchFile) }
        return url
    }

    public var countries: Set<String> { Set(tables.map(\.country)) }

    public var releases: [LifeTable] {
        LifeTableSource.allCases.compactMap { source in tables.first { $0.source == source && $0.basis == .period } }
    }

    public func merging(_ release: [LifeTable]) -> (tables: NativeLifeTables, changed: Int) {
        var tables = self.tables
        var changed = 0
        for candidate in release {
            let same = tables.firstIndex {
                $0.source == candidate.source && $0.country == candidate.country && $0.choice == candidate.choice
                    && $0.basis == candidate.basis
            }
            if let same {
                guard candidate.referenceYear >= tables[same].referenceYear, candidate.version != tables[same].version
                else { continue }
                tables[same] = candidate
            } else {
                tables.append(candidate)
            }
            changed += 1
        }
        return (NativeLifeTables(tables: tables), changed)
    }
}

private struct LifeTableDocument: Decodable {
    let id: String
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
    let projection: ProjectionValues?

    private enum CodingKeys: String, CodingKey {
        case probabilities = "q"
        case rate
        case projection
    }
}

private struct ProjectionValues: Decodable {
    let years: [Int]
    let probabilities: [[Int]]
    let rates: [Double]

    private enum CodingKeys: String, CodingKey {
        case years
        case probabilities = "q"
        case rates
    }
}
