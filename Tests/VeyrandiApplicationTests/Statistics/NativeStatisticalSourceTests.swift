import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Official statistics sources and tables")
struct NativeStatisticalSourceTests {
    private let retrieved = Date(timeIntervalSince1970: 1_790_208_000)

    private func deciles(_ values: [String]) throws -> NativeStatisticalTable.Values {
        .deciles(try values.map { try ExactDecimal($0) })
    }

    private let validCuts = ["100", "200", "300", "400", "500", "600", "700", "800", "900"]

    @Test("Each source names its office, host, series, currency, and attribution")
    func sourceIdentity() {
        #expect(NativeStatisticalSource.geostat.publisher == "National Statistics Office of Georgia")
        #expect(NativeStatisticalSource.eurostat.publisher == "Eurostat")
        #expect(NativeStatisticalSource.rosstat.publisher == "Federal State Statistics Service")
        #expect(NativeStatisticalSource.geostat.host == "pc-axis.geostat.ge")
        #expect(NativeStatisticalSource.eurostat.host == "ec.europa.eu")
        #expect(NativeStatisticalSource.rosstat.host == "rosstat.gov.ru")
        #expect(NativeStatisticalSource.geostat.series == "income.px")
        #expect(NativeStatisticalSource.eurostat.series == "ilc_di01")
        #expect(NativeStatisticalSource.rosstat.series.isEmpty)
        #expect(NativeStatisticalSource.geostat.currency == .gel)
        #expect(NativeStatisticalSource.eurostat.currency == .eur)
        #expect(NativeStatisticalSource.rosstat.currency == .rub)
        #expect(NativeStatisticalSource.geostat.attributionURL?.host == "www.geostat.ge")
        #expect(NativeStatisticalSource.eurostat.attributionURL?.host == "ec.europa.eu")
        #expect(NativeStatisticalSource.rosstat.attributionURL == nil)
    }

    @Test("A source without a readable channel cannot be turned on")
    func channels() {
        #expect(NativeStatisticalSource.geostat.hasChannel)
        #expect(NativeStatisticalSource.eurostat.hasChannel)
        #expect(!NativeStatisticalSource.rosstat.hasChannel)
    }

    @Test("Geographies: Georgia, Russia, and the EU with 27 member states plus the union")
    func geographies() {
        #expect(NativeStatisticalSource.geostat.geographies == ["GE"])
        #expect(NativeStatisticalSource.rosstat.geographies == ["RU"])
        let union = NativeStatisticalSource.eurostat.geographies
        #expect(union.first == "EU27_2020")
        #expect(union.count == 28)
        #expect(Set(union).count == union.count)
        #expect(union.contains("DE") && union.contains("EL") && !union.contains("GR"))
    }

    @Test("A valid Eurostat table and a valid Geostat table are accepted")
    func validTables() throws {
        let eurostat = try NativeStatisticalTable(
            source: .eurostat, geography: "DE", year: 2025, values: deciles(validCuts), release: "2026-01-01",
            retrievedAt: retrieved)
        #expect(eurostat.geography == "DE" && eurostat.year == 2025 && eurostat.release == "2026-01-01")
        let geostat = try NativeStatisticalTable(
            source: .geostat, geography: "GE", year: 2024, values: .monthlyAverage(ExactDecimal("1234.5")),
            release: "2024", retrievedAt: retrieved)
        #expect(geostat.values == .monthlyAverage(try ExactDecimal("1234.5")))
        #expect(geostat.retrievedAt == retrieved)
    }

    @Test("A table is refused for a wrong area, year outside 1990 to 2100, or an empty release")
    func headerRefused() throws {
        let values = try deciles(validCuts)
        func make(_ geography: String, _ year: Int, _ release: String) throws -> NativeStatisticalTable {
            try NativeStatisticalTable(
                source: .eurostat, geography: geography, year: year, values: values, release: release,
                retrievedAt: retrieved)
        }
        #expect(throws: DomainValidationError.self) { try make("GE", 2025, "r") }
        #expect(throws: DomainValidationError.self) { try make("DE", 1989, "r") }
        #expect(throws: DomainValidationError.self) { try make("DE", 2101, "r") }
        #expect(throws: DomainValidationError.self) { try make("DE", 2025, "") }
        #expect(throws: Never.self) { try make("DE", 1990, "r") }
        #expect(throws: Never.self) { try make("DE", 2100, "r") }
    }

    @Test("Deciles need exactly nine positive, strictly rising cut-offs from Eurostat")
    func decileRules() throws {
        func make(_ source: NativeStatisticalSource, _ geography: String, _ cuts: [String]) throws {
            _ = try NativeStatisticalTable(
                source: source, geography: geography, year: 2025, values: deciles(cuts), release: "r",
                retrievedAt: retrieved)
        }
        #expect(throws: DomainValidationError.self) { try make(.eurostat, "DE", Array(validCuts.dropLast())) }
        #expect(throws: DomainValidationError.self) {
            try make(.eurostat, "DE", ["0", "200", "300", "400", "500", "600", "700", "800", "900"])
        }
        #expect(throws: DomainValidationError.self) {
            try make(.eurostat, "DE", ["100", "200", "300", "400", "400", "600", "700", "800", "900"])
        }
        #expect(throws: DomainValidationError.self) {
            try make(.eurostat, "DE", ["100", "200", "300", "400", "500", "600", "700", "900", "800"])
        }
        #expect(throws: DomainValidationError.self) { try make(.geostat, "GE", validCuts) }
    }

    @Test("A monthly average needs a positive value from Geostat")
    func averageRules() throws {
        func make(_ source: NativeStatisticalSource, _ geography: String, _ value: String) throws {
            _ = try NativeStatisticalTable(
                source: source, geography: geography, year: 2025, values: .monthlyAverage(ExactDecimal(value)),
                release: "r", retrievedAt: retrieved)
        }
        #expect(throws: DomainValidationError.self) { try make(.geostat, "GE", "0") }
        #expect(throws: DomainValidationError.self) { try make(.geostat, "GE", "-5") }
        #expect(throws: DomainValidationError.self) { try make(.eurostat, "DE", "10") }
        #expect(throws: Never.self) { try make(.geostat, "GE", "0.01") }
    }
}
