public import Foundation
public import VeyrandiCore

public struct NativeEurostatRelease: Sendable {
    public typealias Decoder = @Sendable (Data, FinancialDate?) throws -> NativeEurostatRelease

    public struct Series: Sendable {
        let country: String
        let choice: LifeTableChoice
        let probabilities: [Double]
        let rate: Double
        let expectation: Double

        public init(
            country: String, choice: LifeTableChoice, probabilities: [Double], rate: Double, expectation: Double
        ) {
            self.country = country
            self.choice = choice
            self.probabilities = probabilities
            self.rate = rate
            self.expectation = expectation
        }
    }

    public static let expectationTolerance = 0.2
    public let year: Int
    public let updated: String
    public let tables: [LifeTable]
    let snapshot: NativeLifeTableSnapshot?

    public init(year: Int, updated: String, series: [Series], response: Data, retrieved: FinancialDate?) throws {
        let terms = try LifeTableTerms(
            source: "Eurostat (\(updated.prefix(10))), Life table by age and sex (demo_mlifetable), "
                + "doi:10.2908/DEMO_MLIFETABLE",
            sourceURL: "https://doi.org/10.2908/DEMO_MLIFETABLE",
            terms: "Eurostat reuse policy (Commission Decision 2011/833/EU)",
            termsURL: "https://ec.europa.eu/eurostat/help/copyright-notice", termsRead: "2026-12-03")
        let version = "Eurostat-\(year)-\(updated.prefix(10))"
        var tables: [LifeTable] = []
        for row in series {
            let table: LifeTable
            do {
                table = try LifeTable(
                    country: row.country, choice: row.choice, source: .eurostat, version: version,
                    referenceYear: year, probabilities: row.probabilities, openRate: row.rate, isModelEstimate: false,
                    terms: terms, retrieved: retrieved)
            } catch {
                NativeFailureLog.record("Eurostat life table", error)
                continue
            }
            guard abs(Self.expectation(table) - row.expectation) <= Self.expectationTolerance else { continue }
            tables.append(table)
        }
        guard !tables.isEmpty else { throw DomainValidationError.invalidValue("no valid Eurostat life table") }
        self.year = year
        self.updated = updated
        self.tables = tables
        snapshot = retrieved.map { .init(retrieved: $0, response: response) }
    }

    static func expectation(_ table: LifeTable) -> Double {
        var alive = 1.0
        var years = 0.0
        for probability in table.probabilities {
            years += alive * (1 - probability / 2)
            alive *= 1 - probability
        }
        return years + alive / table.openRate
    }
}
