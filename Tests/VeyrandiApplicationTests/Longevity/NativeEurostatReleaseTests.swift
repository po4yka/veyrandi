import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

enum EurostatFixture {
    static let ages = ["Y_LT1"] + (1..<95).map { "Y\($0)" } + ["Y_GE95"]

    static func expectation(_ probability: Double, rate: Double) -> Double {
        var alive = 1.0
        var years = 0.0
        for _ in 0..<95 {
            years += alive * (1 - probability / 2)
            alive *= 1 - probability
        }
        return years + alive / rate
    }

    static func response(
        geos: [String] = ["DE", "EL", "US"], year: String = "2025", updated: String = "2027-04-01T11:00:00+0200",
        probability: Double = 0.01, rate: Double = 0.4, expectation published: Double? = nil,
        change: (String, String, String, String) -> Double?? = { _, _, _, _ in nil }
    ) -> Data {
        let indicators = ["PROBDEATH", "DEATHRATE", "LIFEXP"]
        let sexes = ["F", "M", "T"]
        let life = published ?? expectation(probability, rate: rate)
        var values: [String: Double] = [:]
        var offset = 0
        for indicator in indicators {
            for sex in sexes {
                for age in ages {
                    for geo in geos {
                        let normal: Double? =
                            switch indicator {
                            case "PROBDEATH": age == "Y_GE95" ? 1 : probability
                            case "DEATHRATE": age == "Y_GE95" ? rate : probability
                            default: age == "Y_LT1" ? life : nil
                            }
                        let value = change(indicator, sex, age, geo) ?? normal
                        if let value { values[String(offset)] = value }
                        offset += 1
                    }
                }
            }
        }
        func index(_ labels: [String]) -> [String: Int] {
            Dictionary(uniqueKeysWithValues: labels.enumerated().map { ($1, $0) })
        }
        let document: [String: Any] = [
            "version": "2.0", "class": "dataset", "updated": updated,
            "id": ["freq", "indic_de", "sex", "age", "geo", "time"],
            "size": [1, indicators.count, sexes.count, ages.count, geos.count, 1],
            "value": values,
            "dimension": [
                "freq": ["category": ["index": ["A": 0]]], "indic_de": ["category": ["index": index(indicators)]],
                "sex": ["category": ["index": index(sexes)]], "age": ["category": ["index": index(ages)]],
                "geo": ["category": ["index": index(geos)]], "time": ["category": ["index": [year: 0]]],
            ],
        ]
        return (try? JSONSerialization.data(withJSONObject: document)) ?? Data()
    }
}

struct NativeEurostatReleaseTests {
    @Test func completeResponseGivesTheApprovedCountries() throws {
        let day = try FinancialDate(year: 2027, month: 4, day: 2)
        let release = try NativeEurostatMortality.release(data: EurostatFixture.response(), retrieved: day)
        #expect(release.year == 2025)
        #expect(Set(release.tables.map(\.country)) == ["DE", "GR"])
        #expect(release.tables.count == 6)
        for table in release.tables {
            #expect(table.source == .eurostat)
            #expect(table.version == "Eurostat-2025-2027-04-01")
            #expect(table.openAge == 95)
            #expect(table.openRate == 0.4)
            #expect(table.retrieved == day)
            #expect(!table.isModelEstimate)
        }
    }

    @Test func zeroOrMissingProbabilityLeavesOnlyThatTableOut() throws {
        for value: Double? in [0, nil] {
            let data = EurostatFixture.response { indicator, sex, age, geo in
                indicator == "PROBDEATH" && sex == "F" && age == "Y7" && geo == "DE" ? .some(value) : nil
            }
            let release = try NativeEurostatMortality.release(data: data, retrieved: nil)
            #expect(!release.tables.contains { $0.country == "DE" && $0.choice == .female })
            #expect(release.tables.count == 5)
        }
    }

    @Test func lifeExpectancyThatDiffersFromThePublishedValueLeavesTheTablesOut() {
        let data = EurostatFixture.response(
            expectation: EurostatFixture.expectation(0.01, rate: 0.4) + 0.3)
        #expect(throws: DomainValidationError.self) { try NativeEurostatMortality.release(data: data, retrieved: nil) }
    }

    @Test func unusableOpenClassRateLeavesTheTablesOut() {
        let data = EurostatFixture.response { indicator, _, age, _ in
            indicator == "DEATHRATE" && age == "Y_GE95" ? .some(nil) : nil
        }
        #expect(throws: DomainValidationError.self) { try NativeEurostatMortality.release(data: data, retrieved: nil) }
    }

    @Test func responseThatIsNotOneYearOfJSONStatIsRejected() {
        #expect(throws: (any Error).self) {
            try NativeEurostatMortality.release(data: Data("<html>".utf8), retrieved: nil)
        }
        #expect(throws: DomainValidationError.self) {
            try NativeEurostatMortality.release(data: EurostatFixture.response(year: "latest"), retrieved: nil)
        }
        #expect(throws: DomainValidationError.self) {
            try NativeEurostatMortality.release(data: EurostatFixture.response(geos: ["US"]), retrieved: nil)
        }
    }

    @Test func requestNamesOnlyTheFixedCountriesAndIndicators() throws {
        let url = try #require(NativeEurostatMortality.request)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(url.host() == "ec.europa.eu")
        #expect(Set(items.map(\.name)) == ["format", "lang", "lastTimePeriod", "sex", "indic_de", "geo"])
        #expect(items.filter { $0.name == "geo" }.compactMap(\.value) == NativeEurostatMortality.countries)
        #expect(items.filter { $0.name == "indic_de" }.compactMap(\.value) == ["PROBDEATH", "DEATHRATE", "LIFEXP"])
    }

    @Test func invalidDimensionsAndCellIndexesDoNotReachTheTable() throws {
        let response = EurostatFixture.response(geos: ["DE"])
        let original = try #require(JSONSerialization.jsonObject(with: response) as? [String: Any])
        let dimensions = try #require(original["dimension"] as? [String: Any])
        let sizes = try #require(original["size"] as? [Int])
        var overflow = sizes
        overflow[0] = Int.max
        var short = sizes
        short[0] = 0
        var duplicate = try #require(original["id"] as? [String])
        duplicate[1] = duplicate[0]
        var invalid: [[String: Any]] = [["size": overflow], ["size": short], ["id": duplicate]]
        for index in [["A": -1], ["A": 1], ["A": 0, "B": 0]] {
            var wrong = dimensions
            wrong["freq"] = ["category": ["index": index]]
            invalid.append(["dimension": wrong])
        }
        for key in ["-1", "9999999", "00"] {
            var values = try #require(original["value"] as? [String: Any])
            values[key] = 1.0
            invalid.append(["value": values])
        }
        for change in invalid {
            let object = original.merging(change) { _, updated in updated }
            let data = try JSONSerialization.data(withJSONObject: object)
            #expect(throws: DomainValidationError.self) {
                try NativeEurostatMortality.release(data: data, retrieved: nil)
            }
        }
    }

    @Test func mergeReplacesOnlyNewerTablesOfTheSameKind() throws {
        let bundled = try NativeEurostatMortality.release(
            data: EurostatFixture.response(year: "2024", updated: "2026-11-26T11:00:00+0100"), retrieved: nil)
        let base = NativeLifeTables(tables: bundled.tables)
        let same = base.merging(bundled.tables)
        #expect(same.changed == 0)
        let older = try NativeEurostatMortality.release(
            data: EurostatFixture.response(year: "2023", updated: "2027-01-01T11:00:00+0100"), retrieved: nil)
        #expect(base.merging(older.tables).changed == 0)
        let partial = try NativeEurostatMortality.release(data: EurostatFixture.response(geos: ["EL"]), retrieved: nil)
        let merged = base.merging(partial.tables)
        #expect(merged.changed == 3)
        #expect(merged.tables.tables.count == 6)
        #expect(merged.tables.tables.filter { $0.country == "DE" }.allSatisfy { $0.referenceYear == 2024 })
        #expect(merged.tables.tables.filter { $0.country == "GR" }.allSatisfy { $0.referenceYear == 2025 })
    }
}
