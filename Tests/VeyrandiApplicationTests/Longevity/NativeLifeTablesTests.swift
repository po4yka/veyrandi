import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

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

    private func tables(_ source: LifeTableSource, _ basis: LifeTableBasis = .period) throws -> [LifeTable] {
        try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release).tables.filter {
            $0.source == source && $0.basis == basis
        }
    }

    @Test func eachBundledTableHasSingleAgesAUsableOpenClassAndCompleteTerms() throws {
        let bundled = try tables(.unitedNations)
        #expect(bundled.count == 711)
        #expect(Set(bundled.map(\.country)).count == 237)
        let terms = try #require(bundled.first?.terms)
        for table in bundled {
            #expect(table.openAge == 100)
            #expect(table.probabilities.allSatisfy { $0 > 0 && $0 < 1 })
            #expect(table.openRate.isFinite && table.openRate > 0)
            #expect(table.openProbability > 0 && table.openProbability < 1)
            #expect(table.version == "WPP2024-2023")
            #expect(table.referenceYear == 2023)
            #expect(table.terms == terms)
            #expect(table.retrieved == nil)
        }
        #expect(terms.source.contains("World Population Prospects 2024"))
        #expect(terms.terms == "CC BY 3.0 IGO")
        #expect(terms.termsURL == "http://creativecommons.org/licenses/by/3.0/igo/")
        #expect(terms.termsRead == "2026-12-01")
        #expect(terms.sourceURL == "https://population.un.org/wpp/")
    }

    @Test func cohortTablesHoldTheFiveAnchorYears() throws {
        let cohort = try tables(.unitedNations, .cohort)
        #expect(cohort.count == 708)
        for table in cohort {
            #expect(table.version == "WPP2024-2023-cohort")
            #expect(table.projection?.years == [2024, 2035, 2050, 2075, 2100])
        }
        let left = Set(try tables(.unitedNations).map { "\($0.country) \($0.choice)" })
            .subtracting(cohort.map { "\($0.country) \($0.choice)" })
        #expect(left == ["LY female", "PS male", "PS combined"])
    }

    @Test func nationalTablesHaveTheirSourceShapeAndTerms() throws {
        let ons = try tables(.ons)
        #expect(ons.map(\.country) == ["GB", "GB"])
        #expect(Set(ons.map(\.choice)) == [.female, .male])
        #expect(ons.allSatisfy { $0.openAge == 100 && $0.terms.terms == "Open Government Licence v3.0" })
        let nchs = try tables(.nchs)
        #expect(nchs.map(\.country) == ["US", "US", "US"])
        #expect(nchs.allSatisfy { $0.openAge == 100 && $0.referenceYear == 2024 && $0.terms.terms == "Public domain" })
        let eurostat = try tables(.eurostat)
        #expect(eurostat.allSatisfy { $0.openAge == 95 && $0.referenceYear == 2024 && !$0.isModelEstimate })
        #expect(eurostat.allSatisfy { $0.version == "Eurostat-2024-2026-11-26" })
        let approved = Set(NativeEurostatMortality.countries.map { $0 == "EL" ? "GR" : $0 })
        #expect(Set(eurostat.map(\.country)).isSubset(of: approved))
        #expect(eurostat.contains { $0.country == "DE" && $0.choice == .combined })
        #expect(eurostat.contains { $0.country == "GR" })
        #expect(!eurostat.contains { $0.country == "LI" })
        #expect((ons + nchs + eurostat).allSatisfy { $0.projection == nil })
    }

    @Test func nationalLifeExpectancyIsCloseToTheUnitedNationsTable() throws {
        let world = try tables(.unitedNations)
        let national = try tables(.ons) + tables(.nchs) + tables(.eurostat)
        for table in national {
            let other = try #require(world.first { $0.country == table.country && $0.choice == table.choice })
            #expect(abs(expectation(table) - expectation(other)) < 3, "\(table.source) \(table.country)")
        }
    }

    @Test(arguments: [
        ("CN", 77.9529), ("IN", 72.0026), ("DE", 81.3777), ("GB", 81.3015), ("US", 79.3043), ("RU", 73.1541),
        ("GE", 74.4965),
    ])
    func lifeExpectancyAtBirthMatchesThePublishedValue(country: String, published: Double) throws {
        let table = try #require(try tables(.unitedNations).first { $0.country == country && $0.choice == .combined })
        #expect(abs(expectation(table) - published) < 0.2)
    }

    @Test func eachCountryHasTheThreeChoices() throws {
        let bundled = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
        for country in bundled.countries {
            #expect(LongevityEngine.choices(for: country, tables: bundled.tables) == [.female, .male, .combined])
        }
        #expect(LongevityEngine.choices(for: "GB", source: .ons, tables: bundled.tables) == [.female, .male])
        #expect(LongevityEngine.sources(for: "GB", tables: bundled.tables) == [.unitedNations, .ons])
        #expect(LongevityEngine.sources(for: "JP", tables: bundled.tables) == [.unitedNations])
    }

    @Test func modelEstimateMarkFollowsTheSourceMetadata() throws {
        let world = try tables(.unitedNations)
        func marked(_ country: String) -> Bool? { world.first { $0.country == country }?.isModelEstimate }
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
            {"id":"un","version":"T-1","scale":1000000,"source":"S","sourceURL":"U","referenceYear":2023,"terms":"T",
             "termsURL":"L","termsRead":"2026-12-01","countries":{"AA":{"modelEstimate":true,
             "female":{"open":2,"rate":0.3,"q":[10000,20000]},"male":{"open":2,"rate":null,"q":[10000,20000]},
             "combined":{"open":2,"rate":0,"q":[10000,20000]}}}}
            """
        let loaded = try NativeLifeTables(data: Data(document.utf8))
        #expect(loaded.tables.map(\.choice) == [.female])
        #expect(loaded.tables.first?.isModelEstimate == true)
        #expect(loaded.tables.first?.probabilities == [0.01, 0.02])
    }

    @Test func projectionGivesASecondCohortTable() throws {
        let document = """
            {"id":"un","version":"T-1","scale":1000000,"source":"S","sourceURL":"U","referenceYear":2023,"terms":"T",
             "termsURL":"L","termsRead":"2026-12-01","countries":{"AA":{"modelEstimate":false,
             "female":{"open":2,"rate":0.3,"q":[10000,20000],"projection":{"years":[2024,2100],
             "q":[[10000,20000],[5000,10000]],"rates":[0.3,0.2]}}}}}
            """
        let loaded = try NativeLifeTables(data: Data(document.utf8)).tables
        #expect(loaded.map(\.basis) == [.period, .cohort])
        #expect(loaded.map(\.version) == ["T-1", "T-1-cohort"])
        #expect(loaded[1].probability(at: 1, year: 2100) == 0.01)
    }

    @Test func documentWithoutCompleteTermsOrAKnownSourceIsNotLoaded() {
        for (id, terms) in [("un", ""), ("other", "T")] {
            let document = """
                {"id":"\(id)","version":"T-1","scale":1000000,"source":"S","sourceURL":"U","referenceYear":2023,
                 "terms":"\(terms)","termsURL":"L","termsRead":"2026-12-01","countries":{}}
                """
            #expect(throws: DomainValidationError.self) { try NativeLifeTables(data: Data(document.utf8)) }
        }
    }
}
