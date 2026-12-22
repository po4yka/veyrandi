import Foundation
import Testing
import VeyrandiCore

struct LongevityCohortTests {
    private func projection(_ first: Double, _ last: Double, rates: [Double] = [0.30, 0.30]) throws
        -> LifeTableProjection
    {
        try LifeTableProjection(
            years: [2035, 2075],
            probabilities: [Array(repeating: first, count: 100), Array(repeating: last, count: 100)],
            openRates: rates)
    }

    private func cohort(_ projection: LifeTableProjection, source: LifeTableSource = .unitedNations) throws
        -> LifeTable
    {
        try LifeTable(
            country: "AA", choice: .combined, source: source, version: "TEST-2023-cohort", referenceYear: 2023,
            probabilities: Array(repeating: 0.04, count: 100), openRate: 0.30, isModelEstimate: false,
            terms: LongevityFixture.terms(), projection: projection)
    }

    @Test func probabilityBetweenAnchorYearsIsLogLinear() throws {
        let table = try cohort(projection(0.04, 0.01))
        #expect(abs(table.probability(at: 50, year: 2055) - 0.02) < 1e-12)
        #expect(table.basis == .cohort)
    }

    @Test func yearsOutsideTheProjectionUseTheNearestAnchor() throws {
        let table = try cohort(projection(0.04, 0.01, rates: [0.40, 0.20]))
        #expect(table.probability(at: 50, year: 2026) == 0.04)
        #expect(table.probability(at: 50, year: 2140) == 0.01)
        #expect(table.openRate(year: 2140) == 0.20)
        #expect(abs(table.probability(at: 120, year: 2140) - (1 - Foundation.exp(-0.20))) < 1e-12)
    }

    @Test func cohortWithImprovementIsNotShorterThanThePeriodTable() throws {
        let period = try LongevityFixture.table(probabilities: Array(repeating: 0.02, count: 100))
        let improving = try LifeTable(
            country: "AA", choice: .combined, version: "TEST-2023-cohort", referenceYear: 2023,
            probabilities: period.probabilities, openRate: 0.30, isModelEstimate: false,
            terms: LongevityFixture.terms(),
            projection: LifeTableProjection(
                years: [2026, 2100],
                probabilities: [Array(repeating: 0.02, count: 100), Array(repeating: 0.01, count: 100)],
                openRates: [0.30, 0.20]))
        let day = try LongevityFixture.day()
        let periodEstimate = try LongevityEngine.estimate(
            profile: LongevityFixture.profile(age: 40), tables: [period, improving], models: [], on: day
        ).get()
        let cohortProfile = LongevityProfile(country: "AA", birthYear: 1986, choice: .combined, basis: .cohort)
        let cohortEstimate = try LongevityEngine.estimate(
            profile: cohortProfile, tables: [period, improving], models: [], on: day
        ).get()
        #expect(periodEstimate.table.basis == .period)
        #expect(cohortEstimate.table.basis == .cohort)
        #expect(cohortEstimate.medianYears > periodEstimate.medianYears)
        #expect(cohortEstimate.highYears >= periodEstimate.highYears)
    }

    @Test func profileSelectsTheTableOfItsSourceAndBasis() throws {
        let world = try LongevityFixture.table()
        let national = try LifeTable(
            country: "AA", choice: .female, source: .ons, version: "ONS-T", referenceYear: 2023,
            probabilities: Array(repeating: 0.01, count: 100), openRate: 0.30, isModelEstimate: false,
            terms: LongevityFixture.terms())
        let tables = [world, national]
        #expect(LongevityEngine.sources(for: "AA", tables: tables) == [.unitedNations, .ons])
        #expect(LongevityEngine.choices(for: "AA", source: .ons, tables: tables) == [.female])
        #expect(
            LongevityEngine.bases(for: "AA", source: .unitedNations, choice: .combined, tables: tables) == [.period])
        let profile = LongevityProfile(country: "AA", birthYear: 1990, choice: .female, source: .ons)
        #expect(LongevityEngine.table(for: profile, in: tables) == national)
        let missing = LongevityProfile(country: "AA", birthYear: 1990, choice: .combined, source: .ons)
        #expect(LongevityEngine.table(for: missing, in: tables) == nil)
        let result = LongevityEngine.estimate(
            profile: missing, tables: tables, models: [], on: try LongevityFixture.day())
        #expect(result == .failure(.unsupportedCountry))
    }

    @Test func projectionWithoutCompleteAnchorsIsRejected() throws {
        #expect(throws: DomainValidationError.self) {
            try LifeTableProjection(years: [2035], probabilities: [[0.01]], openRates: [0.3])
        }
        #expect(throws: DomainValidationError.self) {
            try LifeTableProjection(years: [2075, 2035], probabilities: [[0.01], [0.01]], openRates: [0.3, 0.3])
        }
        #expect(throws: DomainValidationError.self) {
            try LifeTableProjection(years: [2035, 2075], probabilities: [[0.01], [0]], openRates: [0.3, 0.3])
        }
        #expect(throws: DomainValidationError.self) {
            try cohort(
                LifeTableProjection(years: [2035, 2075], probabilities: [[0.01], [0.01]], openRates: [0.3, 0.3]))
        }
    }
}
