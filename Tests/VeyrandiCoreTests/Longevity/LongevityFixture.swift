import Foundation
import VeyrandiCore

enum LongevityFixture {
    static let version = "TEST-2023"

    static func terms() throws -> LifeTableTerms {
        try LifeTableTerms(
            source: "Synthetic source", sourceURL: "https://example.test/tables", terms: "Synthetic terms",
            termsURL: "https://example.test/terms", termsRead: "2026-12-01")
    }

    static func table(
        country: String = "AA", choice: LifeTableChoice = .combined, version: String = version,
        probabilities: [Double] = Array(repeating: 0.01, count: 100), openRate: Double? = 0.30,
        isModelEstimate: Bool = false
    ) throws -> LifeTable {
        try LifeTable(
            country: country, choice: choice, version: version, referenceYear: 2023, probabilities: probabilities,
            openRate: openRate, isModelEstimate: isModelEstimate, terms: terms())
    }

    static func rangeTable() throws -> LifeTable {
        let first = 1 - Foundation.pow(0.8999, 1.0 / 30)
        let second = 1 - Foundation.pow(0.4999 / 0.8999, 1.0 / 10)
        let third = 1 - Foundation.pow(0.0999 / 0.4999, 1.0 / 10)
        let probabilities =
            Array(repeating: 0.001, count: 30) + Array(repeating: first, count: 30)
            + Array(repeating: second, count: 10) + Array(repeating: third, count: 10)
            + Array(repeating: 0.3, count: 20)
        return try table(probabilities: probabilities)
    }

    static func profile(
        age: Int, country: String = "AA", choice: LifeTableChoice = .combined,
        levels: [LongevityFactor: String] = [:]
    ) -> LongevityProfile {
        LongevityProfile(country: country, birthYear: 2026 - age, choice: choice, levels: levels)
    }

    static func day() throws -> FinancialDate { try FinancialDate(year: 2026, month: 7, day: 1) }

    static func calibration(coversLimits: Bool = true) throws -> LongevityCalibration {
        try LongevityCalibration(
            method: "Synthetic prevalence weighting", validation: "Synthetic absolute risk check",
            coversLimits: coversLimits)
    }

    static func model(
        levels: [LongevityFactor: String] = [.smoking: "current"], multiplier: Double = 2,
        ages: ClosedRange<Int> = 0...150, country: String = "AA", version: String = version,
        citation: String = "Synthetic study, 2026", calibrated: Bool = true, coversLimits: Bool = true
    ) throws -> LongevityModel {
        try LongevityModel(
            citation: citation, population: "Synthetic cohort", referenceGroup: "Never smokers",
            readDate: "2026-12-01", country: country, choice: .combined, tableVersion: version, levels: levels,
            ages: ages, multiplier: multiplier,
            calibration: calibrated ? try calibration(coversLimits: coversLimits) : nil)
    }

    static func rangeEstimate() throws -> LongevityEstimate {
        try LongevityEngine.estimate(profile: profile(age: 30), tables: [rangeTable()], models: [], on: day()).get()
    }
}
