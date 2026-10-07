import Foundation
import Testing
@testable import VeyrandiCore

struct FXFreshnessTests {
    static func day(_ offset: Int = 0) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: 10, day: 10).adding(days: offset)
    }

    static func contributor(_ offset: Int, excluded: Bool = false) throws -> FXContributor {
        try FXContributor(provider: "P\(offset)", date: day(offset), rate: ExactDecimal("2"), excluded: excluded)
    }

    static func evidence(
        kind: FXRateKind = .blendedReference, contributors: [FXContributor]
    ) throws -> FXEvidence {
        try FXEvidence(provider: "FRANKFURTER", referenceDate: day(), kind: kind, contributors: contributors)
    }

    @Test func blendedFreshnessIsTheOldestNonExcludedContributor() throws {
        let evidence = try Self.evidence(contributors: [
            Self.contributor(-10), Self.contributor(0), Self.contributor(-30, excluded: true),
        ])
        #expect(try evidence.freshnessDate == Self.day(-10))
    }

    @Test func blendedWithOnlyExcludedContributorsUsesTheReferenceDate() throws {
        let evidence = try Self.evidence(contributors: [Self.contributor(-30, excluded: true)])
        #expect(try evidence.freshnessDate == Self.day())
    }

    @Test func blendedWithoutContributorsUsesTheReferenceDate() throws {
        #expect(try Self.evidence(contributors: []).freshnessDate == Self.day())
    }

    @Test func contributorNewerThanTheReferenceDateIsCapped() throws {
        let evidence = try Self.evidence(contributors: [Self.contributor(2)])
        #expect(try evidence.freshnessDate == Self.day())
    }

    @Test func nonBlendedKindIgnoresContributors() throws {
        let evidence = try Self.evidence(kind: .officialReference, contributors: [Self.contributor(-10)])
        #expect(try evidence.freshnessDate == Self.day())
    }

    private func blendedRow(base: String, quote: String, contributorOffset: Int) throws -> FXObservation {
        FXObservation(
            source: .frankfurter, quote: try FXQuote(base: base, quote: quote, value: ExactDecimal("2")),
            evidence: try Self.evidence(contributors: [Self.contributor(contributorOffset)]))
    }

    @Test func conversionFreshnessIsTheOldestLeg() throws {
        let table = try FXTable(
            source: .frankfurter,
            observations: [
                blendedRow(base: "USD", quote: "EUR", contributorOffset: -8),
                blendedRow(base: "EUR", quote: "GEL", contributorOffset: 0),
            ],
            retrievedAt: Date(timeIntervalSince1970: 0))
        let result = try FXConversion.resolve(
            table: table, from: "USD", to: "GEL", asOf: Self.day(), kind: .blendedReference)
        #expect(result.legs.count == 2)
        #expect(result.date == (try Self.day()))
        #expect(try result.freshnessDate == Self.day(-8))
    }

    @Test func identityAndOfficialConversionsUseTheirDate() throws {
        let row = FXObservation(
            source: .nbg, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.6")),
            evidence: try FXEvidence(provider: "NBG", referenceDate: Self.day(-1), kind: .officialReference))
        let table = try FXTable(source: .nbg, observations: [row], retrievedAt: Date(timeIntervalSince1970: 0))
        let direct = try FXConversion.resolve(
            table: table, from: "USD", to: "GEL", asOf: Self.day(), kind: .officialReference)
        #expect(try direct.freshnessDate == Self.day(-1))
        let identity = try FXConversion.resolve(
            table: table, from: "USD", to: "USD", asOf: Self.day(), kind: .officialReference)
        #expect(try identity.freshnessDate == Self.day())
    }
}
