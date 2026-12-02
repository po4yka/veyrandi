import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLifeTablesTests {
    private func expectation(_ table: LifeTable) -> Double {
        var alive = 1.0
        var years = 0.0
        for probability in table.probabilities {
            years += alive * (1 - probability / 2)
            alive *= 1 - probability
        }
        return years + alive / table.openRate
    }

    @Test func eachBundledTableHasSingleAgesAUsableOpenClassAndCompleteTerms() throws {
        let bundled = try NativeLifeTables.bundled()
        #expect(bundled.version == "WPP2024-2023")
        #expect(bundled.referenceYear == 2023)
        #expect(bundled.tables.count == 711)
        #expect(bundled.countries.count == 237)
        for table in bundled.tables {
            #expect(table.openAge == 100)
            #expect(table.probabilities.allSatisfy { $0 > 0 && $0 < 1 })
            #expect(table.openRate.isFinite && table.openRate > 0)
            #expect(table.openProbability > 0 && table.openProbability < 1)
            #expect(table.version == bundled.version)
            #expect(table.referenceYear == 2023)
            #expect(table.terms == bundled.terms)
        }
        #expect(bundled.terms.source.contains("World Population Prospects 2024"))
        #expect(bundled.terms.terms == "CC BY 3.0 IGO")
        #expect(bundled.terms.termsURL == "http://creativecommons.org/licenses/by/3.0/igo/")
        #expect(bundled.terms.termsRead == "2026-12-01")
        #expect(bundled.terms.sourceURL == "https://population.un.org/wpp/")
    }

    @Test(arguments: [
        ("CN", 77.9529), ("IN", 72.0026), ("DE", 81.3777), ("GB", 81.3015), ("US", 79.3043), ("RU", 73.1541),
        ("GE", 74.4965),
    ])
    func lifeExpectancyAtBirthMatchesThePublishedValue(country: String, published: Double) throws {
        let bundled = try NativeLifeTables.bundled()
        let table = try #require(bundled.tables.first { $0.country == country && $0.choice == .combined })
        #expect(abs(expectation(table) - published) < 0.2)
    }

    @Test func eachCountryHasTheThreeChoices() throws {
        let bundled = try NativeLifeTables.bundled()
        for country in bundled.countries {
            #expect(LongevityEngine.choices(for: country, tables: bundled.tables) == [.female, .male, .combined])
        }
    }

    @Test func modelEstimateMarkFollowsTheSourceMetadata() throws {
        let bundled = try NativeLifeTables.bundled()
        func marked(_ country: String) -> Bool? { bundled.tables.first { $0.country == country }?.isModelEstimate }
        #expect(marked("CN") == true)
        #expect(marked("IN") == true)
        #expect(marked("GE") == true)
        #expect(marked("DE") == false)
        #expect(marked("GB") == false)
        #expect(marked("US") == false)
        #expect(marked("RU") == false)
    }

    @Test func tableWithoutAUsableOpenClassRateIsNotLoaded() throws {
        let document = """
            {"version":"T-1","scale":1000000,"source":"S","sourceURL":"U","referenceYear":2023,"terms":"T",
             "termsURL":"L","termsRead":"2026-12-01","countries":{"AA":{"modelEstimate":true,
             "female":{"open":2,"rate":0.3,"q":[10000,20000]},"male":{"open":2,"rate":null,"q":[10000,20000]},
             "combined":{"open":2,"rate":0,"q":[10000,20000]}}}}
            """
        let loaded = try NativeLifeTables(data: Data(document.utf8))
        #expect(loaded.tables.map(\.choice) == [.female])
        #expect(loaded.tables.first?.isModelEstimate == true)
        #expect(loaded.tables.first?.probabilities == [0.01, 0.02])
    }

    @Test func documentWithoutCompleteTermsIsNotLoaded() {
        let document = """
            {"version":"T-1","scale":1000000,"source":"S","sourceURL":"U","referenceYear":2023,"terms":"",
             "termsURL":"L","termsRead":"2026-12-01","countries":{}}
            """
        #expect(throws: DomainValidationError.self) { try NativeLifeTables(data: Data(document.utf8)) }
    }
}
