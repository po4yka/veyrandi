import Foundation
import Testing
import VeyrandiCore

struct StatisticsRecordValidationTests {
    private func definition(geography: String = "XX", year: Int = 2026) throws -> ComparisonDefinition {
        try ComparisonDefinition(
            metric: .income, geography: geography, population: .person, referenceYear: year, reportingCurrency: .usd)
    }

    @Test func comparisonDefinitionRejectsAnEmptyGeographyAndAYearOutsideTheCalendarRange() throws {
        let invalid = DomainValidationError.invalidValue("comparison definition")
        #expect(throws: invalid) { try definition(geography: "") }
        #expect(throws: invalid) { try definition(year: 0) }
        #expect(throws: invalid) { try definition(year: 10_000) }
        #expect(try definition(year: 9_999).referenceYear == 9_999)
    }

    @Test func provenanceRejectsEmptyTextAndObservationBeforePublication() throws {
        let published = Date(timeIntervalSince1970: 100)
        let invalid = DomainValidationError.invalidValue("statistical provenance")
        #expect(throws: invalid) {
            try StatisticalProvenance(
                publisher: "", seriesID: "series", releaseRevision: "1", publishedAt: nil, observedAt: published)
        }
        #expect(throws: invalid) {
            try StatisticalProvenance(
                publisher: "office", seriesID: "series", releaseRevision: "1", publishedAt: published,
                observedAt: Date(timeIntervalSince1970: 99))
        }
        let accepted = try StatisticalProvenance(
            publisher: "office", seriesID: "series", releaseRevision: "1", publishedAt: published,
            observedAt: published)
        #expect(accepted.observedAt == published)
    }

    @Test func formulaInputNeedsANameAndKeepsItsReferences() throws {
        let space = SpaceID()
        let reference = ScopedReference<Account>(spaceID: space, id: EntityID<Account>())
        let pointer = EntityPointer(reference)
        #expect(throws: DomainValidationError.invalidValue("formula input")) {
            try FormulaInput(name: "", value: .unknown(reason: "none"))
        }
        let input = try FormulaInput(name: "balance", value: .unknown(reason: "none"), references: [pointer])
        #expect(input.references == [pointer])
        try input.require(spaceID: space)
        #expect(throws: DomainValidationError.scopeMismatch) { try input.require(spaceID: SpaceID()) }
    }

    @Test func aKnownFactCannotBeMarkedUnavailable() throws {
        #expect(throws: DomainValidationError.invalidValue("known unavailable fact")) {
            try FactResult(value: .quantity(ExactDecimal("1"), unit: "item"), precision: .unavailable)
        }
    }
}
