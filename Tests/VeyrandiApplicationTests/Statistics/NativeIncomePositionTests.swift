import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native statistical sources and the income comparison")
struct NativeIncomePositionTests {
    private static let germany = ["14556", "18789", "22240", "25499", "28891", "32676", "37343", "43525", "54971"]

    private func eurostat(_ cuts: [String] = germany) throws -> NativeStatisticalTable {
        try .init(
            source: .eurostat, geography: "DE", year: 2025, values: .deciles(cuts.map { try ExactDecimal($0) }),
            release: "2026-10-23T23:00:00+0200", retrievedAt: Date(timeIntervalSince1970: 1_800_000_000))
    }

    private func profile(
        _ monthly: String, _ currency: Currency = .eur, adults: Int = 1, children: Int = 0
    ) throws -> NativeIncomeProfile {
        try .init(monthlyHouseholdIncome: Money(monthly, currency: currency), adults: adults, children: children)
    }

    @Test("The modified OECD scale: 1 for the first adult, 0.5 for each other adult, 0.3 for each child")
    func scale() throws {
        #expect(
            try NativeIncomePosition.equivalenceScale(profile("1", adults: 2, children: 2))
                == ExactRational(ExactDecimal("2.1")))
        #expect(try NativeIncomePosition.equivalenceScale(profile("1")) == .one)
    }

    @Test("Deciles give the band of people with a lower equivalised income, the tails, and a point on a cut-off")
    func deciles() throws {
        let table = try eurostat()
        #expect(try NativeIncomePosition.fact(profile("2500"), table: table) == .lowerIncomeShare(lower: 50, upper: 60))
        #expect(
            try NativeIncomePosition.fact(profile("5250", adults: 2, children: 2), table: table)
                == .lowerIncomeShare(lower: 50, upper: 60))
        #expect(try NativeIncomePosition.fact(profile("1000"), table: table) == .lowerIncomeShare(lower: 0, upper: 10))
        #expect(
            try NativeIncomePosition.fact(profile("5000"), table: table) == .lowerIncomeShare(lower: 90, upper: 100))
        #expect(try NativeIncomePosition.fact(profile("1213"), table: table) == .lowerIncomeShare(lower: 10, upper: 10))
    }

    @Test("A Geostat average gives a ratio of the income per person, never a rank")
    func average() throws {
        let table = try NativeStatisticalTable(
            source: .geostat, geography: "GE", year: 2025, values: .monthlyAverage(ExactDecimal("630.7")),
            release: "2025|630.7", retrievedAt: Date())
        #expect(
            try NativeIncomePosition.fact(profile("3000", .gel, adults: 2, children: 1), table: table)
                == .timesAverage(ExactDecimal("1.6")))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeIncomePosition.fact(profile("3000", adults: 2, children: 1), table: table)
        }
    }

    @Test("A table holds nine rising cut-offs of its own source and a known area")
    func tableRules() throws {
        #expect(throws: DomainValidationError.self) { try eurostat(Array(Self.germany.prefix(8))) }
        #expect(throws: DomainValidationError.self) { try eurostat(["20000"] + Self.germany.dropFirst()) }
        #expect(throws: DomainValidationError.self) {
            try NativeStatisticalTable(
                source: .eurostat, geography: "GE", year: 2025, values: .deciles([]), release: "r", retrievedAt: Date())
        }
        #expect(throws: DomainValidationError.self) {
            try NativeStatisticsSourceState(source: .worldBank, geography: "GE")
        }
    }

    @Test("Each source turns off by itself; a saved fact reads as old after a new release or when its source is off")
    func preferences() throws {
        let table = try eurostat()
        let enabled = try NativeStatisticsPreferences().replacing(
            .eurostat, with: NativeStatisticsSourceState(source: .eurostat, geography: "DE", table: table)
        )
        .replacing(.geostat, with: NativeStatisticsSourceState(source: .geostat, geography: "GE"))
        .with(profile: profile("2500"))
        #expect(enabled.sources.map(\.source) == [.eurostat, .geostat])
        #expect(try enabled.currentFacts().map(\.fact) == [.lowerIncomeShare(lower: 50, upper: 60)])
        let saved = NativeRetainedFact(
            source: .eurostat, geography: "DE", year: 2025, release: table.release,
            fact: .lowerIncomeShare(lower: 50, upper: 60), savedAt: Date())
        let kept = try enabled.with(facts: [saved])
        #expect(!kept.isOld(saved))
        let newer = try NativeStatisticalTable(
            source: .eurostat, geography: "DE", year: 2026, values: table.values, release: "next", retrievedAt: Date())
        let released = try kept.replacing(
            .eurostat, with: NativeStatisticsSourceState(source: .eurostat, geography: "DE", table: newer))
        #expect(released.isOld(saved))
        let off = try kept.replacing(.eurostat, with: nil)
        #expect(off.sources.map(\.source) == [.geostat])
        #expect(off.facts == [saved])
        #expect(off.isOld(saved))
    }
}
