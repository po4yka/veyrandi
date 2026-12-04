import Foundation
import Testing
@testable import VeyrandiApplication
@testable import VeyrandiCore
@testable import VeyrandiUI

struct NativeLongevityTextTests {
    private let local = Localizer(locale: Locale(identifier: "en_US"))

    @Test func countsAndRangesUseTheLocaleAndTheCalculationDay() throws {
        let shown = local.dayCount(12345)
        #expect(shown.shown == "\u{2248}\u{00A0}12,345 days")
        #expect(shown.spoken == "about 12,345 days")
        #expect(local.years(1) == "1 year")
        #expect(local.years(3) == "3 years")
        let calculated = try FinancialDate(year: 2026, month: 12, day: 4)
        #expect(local.day(calculated) == "Dec 4, 2026")
        let count = NativeLongevityCount(
            days: 12345, calculated: calculated, lowYears: 80, medianYears: 86, highYears: 92)
        #expect(local.countRange(count) == "Range 80 to 92 years, calculated Dec 4, 2026")
        #expect(local.groupRange(count) == "Group range, calculated Dec 4, 2026")
    }

    @Test func tableNamesCoverEachChoiceSourceAndBasis() {
        #expect(LifeTableChoice.allCases.map(local.tableChoice) == ["Female", "Male", "Combined"])
        #expect(
            LifeTableSource.allCases.map(local.tableSource) == ["United Nations", "Eurostat", "ONS", "CDC NCHS"])
        #expect(
            LifeTableBasis.allCases.map(local.tableBasis) == ["Current (period table)", "Projected (cohort table)"])
        #expect(local.country("DE") == "Germany")
    }

    @Test(arguments: [
        (LifeTableChoice.female, "female"), (.male, "male"), (.combined, "combined"),
    ])
    func groupAndYearRangeNameTheTableAndTheAge(choice: LifeTableChoice, name: String) throws {
        let estimate = try Self.estimate(choice)
        #expect(
            local.estimateGroup(estimate)
                == "Average for residents of Germany at age 40, \(name) life table. No risk adjustment.")
        #expect(local.yearRange(estimate) == "80 to 92 years")
    }

    @Test func sharesKeepTheDigitsOfTheLowerValue() throws {
        #expect(local.lifeSharePoint(try ExactDecimal("12.5")) == "about 12.5%")
        #expect(local.lifeSharePoint(try ExactDecimal("40")) == "about 40%")
        #expect(local.lifeShare(try ExactDecimal("12.5")...ExactDecimal("14.5")) == "12.5% to 14.5%")
    }

    private static func estimate(_ choice: LifeTableChoice) throws -> LongevityEstimate {
        let table = try LifeTable(
            country: "DE", choice: choice, version: "synthetic", referenceYear: 2024, probabilities: [0.5],
            openRate: 0.5, isModelEstimate: false,
            terms: LifeTableTerms(source: "S", sourceURL: "U", terms: "T", termsURL: "V", termsRead: "D"))
        return LongevityEstimate(
            age: 40, lowYears: 80, medianYears: 86, highYears: 92, table: table, models: [], unadjustedAges: [],
            limitApplied: false, extensionAge: nil)
    }
}
