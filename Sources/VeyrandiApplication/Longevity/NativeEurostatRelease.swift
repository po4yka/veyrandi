public import Foundation
public import VeyrandiCore

public struct NativeEurostatRelease: Sendable {
    public static let countries = [
        "AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "EL", "ES", "FI", "FR", "HR", "HU", "IE", "IT", "LT", "LU",
        "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK", "IS", "LI", "NO", "CH", "AL", "BA", "GE", "MD", "ME",
        "MK", "RS", "TR", "UA",
    ]
    public static let expectationTolerance = 0.2
    static let openAge = 95
    static let sexes: [(code: String, choice: LifeTableChoice)] = [("F", .female), ("M", .male), ("T", .combined)]

    public static var request: URL? {
        var components = URLComponents(
            string: "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/demo_mlifetable")
        components?.queryItems =
            [
                .init(name: "format", value: "JSON"), .init(name: "lang", value: "EN"),
                .init(name: "lastTimePeriod", value: "1"),
            ] + sexes.map { URLQueryItem(name: "sex", value: $0.code) }
            + ["PROBDEATH", "DEATHRATE", "LIFEXP"].map { URLQueryItem(name: "indic_de", value: $0) }
            + countries.map { URLQueryItem(name: "geo", value: $0) }
        return components?.url
    }

    public let year: Int
    public let updated: String
    public let tables: [LifeTable]

    public init(data: Data, retrieved: FinancialDate?) throws {
        let set = try JSONDecoder().decode(JSONStat.self, from: data)
        guard set.id.count == set.size.count,
            let times = set.dimension["time"]?.category.index, times.count == 1, let time = times.keys.first,
            let year = Int(time), let updated = set.updated, updated.count >= 10,
            let geos = set.dimension["geo"]?.category.index, let ages = set.dimension["age"]?.category.index,
            set.dimension["sex"] != nil, set.dimension["indic_de"] != nil
        else { throw DomainValidationError.invalidValue("Eurostat life table response with one year required") }
        let terms = try LifeTableTerms(
            source: "Eurostat (\(updated.prefix(10))), Life table by age and sex (demo_mlifetable), "
                + "doi:10.2908/DEMO_MLIFETABLE",
            sourceURL: "https://doi.org/10.2908/DEMO_MLIFETABLE",
            terms: "Eurostat reuse policy (Commission Decision 2011/833/EU)",
            termsURL: "https://ec.europa.eu/eurostat/help/copyright-notice", termsRead: "2026-12-03")
        let version = "Eurostat-\(year)-\(updated.prefix(10))"
        func value(_ indicator: String, _ sex: String, _ age: String, _ geo: String) -> Double? {
            set.value(at: ["freq": "A", "indic_de": indicator, "sex": sex, "age": age, "geo": geo, "time": time])
        }
        var tables: [LifeTable] = []
        for geo in geos.keys.sorted() where Self.countries.contains(geo) {
            for (code, choice) in Self.sexes {
                let labels = ["Y_LT1"] + (1..<Self.openAge).map { "Y\($0)" }
                guard labels.allSatisfy({ ages[$0] != nil }) else { continue }
                let probabilities = labels.compactMap { value("PROBDEATH", code, $0, geo) }
                guard probabilities.count == labels.count,
                    let rate = value("DEATHRATE", code, "Y_GE\(Self.openAge)", geo),
                    let published = value("LIFEXP", code, "Y_LT1", geo)
                else { continue }
                let table: LifeTable
                do {
                    table = try LifeTable(
                        country: geo == "EL" ? "GR" : geo, choice: choice, source: .eurostat, version: version,
                        referenceYear: year, probabilities: probabilities, openRate: rate, isModelEstimate: false,
                        terms: terms, retrieved: retrieved)
                } catch {
                    NativeFailureLog.record("Eurostat life table", error)
                    continue
                }
                guard abs(Self.expectation(table) - published) <= Self.expectationTolerance else { continue }
                tables.append(table)
            }
        }
        guard !tables.isEmpty else { throw DomainValidationError.invalidValue("no valid Eurostat life table") }
        self.year = year
        self.updated = updated
        self.tables = tables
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

private struct JSONStatDimension: Decodable {
    struct Category: Decodable { let index: [String: Int] }
    let category: Category
}

private struct JSONStat: Decodable {

    let id: [String]
    let size: [Int]
    let value: [String: Double]
    let dimension: [String: JSONStatDimension]
    let updated: String?

    func value(at labels: [String: String]) -> Double? {
        var offset = 0
        for (name, count) in zip(id, size) {
            guard let label = labels[name], let position = dimension[name]?.category.index[label], position < count
            else { return nil }
            offset = offset * count + position
        }
        return value[String(offset)]
    }
}
