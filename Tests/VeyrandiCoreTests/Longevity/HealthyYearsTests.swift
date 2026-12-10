import Foundation
import Testing
import VeyrandiCore

@Suite("Healthy years")
struct HealthyYearsTests {
    private func healthy(
        country: String = "AA", prevalence: [Double] = [0.2, 0.5], bands: [Int] = [16, 65]
    ) throws -> HealthyYearsTable {
        try HealthyYearsTable(
            country: country, choice: .combined, year: 2024, bandStarts: bands, prevalence: prevalence,
            terms: LongevityFixture.terms())
    }

    private func expectation(_ table: LifeTable, from age: Int) -> Double {
        var alive = 1.0
        var years = 0.0
        for probability in table.probabilities[age...] {
            years += alive * (1 - probability / 2)
            alive *= 1 - probability
        }
        return years + alive / table.openRate
    }

    @Test func noLimitationGivesTheLifeExpectancy() throws {
        let life = try LongevityFixture.table()
        let years = HealthyYearsEngine.sullivan(life: life, healthy: try healthy(prevalence: [0, 0]), age: 40)
        #expect(abs(years - expectation(life, from: 40)) < 1e-9)
    }

    @Test func eachBandRemovesItsShareOfThePersonYears() throws {
        let life = try LongevityFixture.table()
        let years = HealthyYearsEngine.sullivan(life: life, healthy: try healthy(prevalence: [0.2, 0.2]), age: 40)
        #expect(abs(years - 0.8 * expectation(life, from: 40)) < 1e-9)
        let banded = HealthyYearsEngine.sullivan(life: life, healthy: try healthy(), age: 40)
        let before = expectation(life, from: 40) - expectation(life, from: 65) * Foundation.pow(0.99, 25)
        let after = expectation(life, from: 65) * Foundation.pow(0.99, 25)
        #expect(abs(banded - (0.8 * before + 0.5 * after)) < 1e-9)
    }

    @Test func theYearsAtAnAgeDoNotDependOnEarlierUnderflow() throws {
        let life = try LongevityFixture.table(probabilities: Array(repeating: 0.999, count: 110), openRate: 0.5)
        let years = HealthyYearsEngine.sullivan(life: life, healthy: try healthy(prevalence: [0, 0]), age: 109)
        #expect(abs(years - 0.5025) < 1e-12)
    }

    @Test func ageInTheOpenClassUsesItsRate() throws {
        let life = try LongevityFixture.table()
        let years = HealthyYearsEngine.sullivan(life: life, healthy: try healthy(), age: 105)
        #expect(abs(years - 0.5 / 0.30) < 1e-12)
    }

    @Test func profileWithASourceHasHealthyYearsBelowItsRemainingLife() throws {
        let life = try LongevityFixture.table()
        let result = HealthyYearsEngine.remaining(
            profile: LongevityFixture.profile(age: 40), lifeTables: [life], healthyTables: [try healthy()],
            on: try LongevityFixture.day())
        let value = try result.get()
        let remaining = expectation(life, from: 40)
        #expect(value.age == 40)
        #expect(value.years > 0 && value.years < remaining)
    }

    @Test func countryWithoutAnApprovedSourceIsUnavailable() throws {
        let profile = LongevityFixture.profile(age: 40)
        let lives = [try LongevityFixture.table()]
        let today = try LongevityFixture.day()
        let result = HealthyYearsEngine.remaining(
            profile: profile, lifeTables: lives, healthyTables: [try healthy(country: "BB")], on: today)
        #expect(result == .failure(.noSource))
        #expect(throws: Never.self) {
            try LongevityEngine.estimate(profile: profile, tables: lives, models: [], on: today).get()
        }
    }

    @Test func ageBelowTheFirstBandAndMissingProfileAreUnavailable() throws {
        let lives = [try LongevityFixture.table()]
        let today = try LongevityFixture.day()
        #expect(
            HealthyYearsEngine.remaining(
                profile: LongevityFixture.profile(age: 10), lifeTables: lives, healthyTables: [try healthy()],
                on: today) == .failure(.ageBelowSource))
        #expect(
            HealthyYearsEngine.remaining(profile: nil, lifeTables: lives, healthyTables: [try healthy()], on: today)
                == .failure(.estimate(.noProfile)))
    }

    @Test func invalidTablesAreRejected() throws {
        #expect(throws: DomainValidationError.self) { try healthy(prevalence: [0.2]) }
        #expect(throws: DomainValidationError.self) { try healthy(prevalence: [0.2, 1.2]) }
        #expect(throws: DomainValidationError.self) { try healthy(bands: [65, 16]) }
    }

    @Test func shareAgainstHealthyYearsUsesTheAverage() throws {
        let value = HealthyYears(age: 40, years: 20, table: try healthy(prevalence: [0, 0]))
        let share = try LifeTimeShare(hours: ExactRational(ExactDecimal(integer: 8766)), healthy: value)
        #expect(share.percent == (try ExactDecimal("5.0"))...(try ExactDecimal("5.0")))
    }
}
