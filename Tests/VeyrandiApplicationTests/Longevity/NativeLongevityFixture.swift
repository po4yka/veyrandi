import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

enum NativeLongevityFixture {
    static func terms() throws -> LifeTableTerms {
        try LifeTableTerms(
            source: "Synthetic source", sourceURL: "https://example.test/tables", terms: "Synthetic terms",
            termsURL: "https://example.test/terms", termsRead: "2026-12-01")
    }

    static func table(
        _ country: String, _ choice: LifeTableChoice, version: String, probabilities: [Double]
    ) throws -> LifeTable {
        try LifeTable(
            country: country, choice: choice, version: version, referenceYear: 2023, probabilities: probabilities,
            openRate: 0.30, isModelEstimate: false, terms: terms())
    }

    static func fortyYears() -> [Double] {
        let first = 1 - pow(0.8999, 1.0 / 30)
        let second = 1 - pow(0.4999 / 0.8999, 1.0 / 10)
        let third = 1 - pow(0.0999 / 0.4999, 1.0 / 10)
        return Array(repeating: 0.001, count: 36) + Array(repeating: first, count: 30)
            + Array(repeating: second, count: 10) + Array(repeating: third, count: 10)
            + Array(repeating: 0.3, count: 14)
    }

    static func twentyYears() -> [Double] {
        Array(repeating: 1 - pow(0.4999, 1.0 / 20), count: 100)
    }

    static func tables(version: String = "TEST-2023") throws -> NativeLifeTables {
        NativeLifeTables(
            tables: [
                try table("AA", .combined, version: version, probabilities: fortyYears()),
                try table("BB", .combined, version: version, probabilities: twentyYears()),
                try table("CC", .female, version: version, probabilities: fortyYears()),
                try table("CC", .male, version: version, probabilities: fortyYears()),
            ])
    }

    static func store() -> NativeLongevityStore {
        NativeLongevityStore(
            url: FileManager.default.temporaryDirectory.appending(path: "longevity-\(UUID().uuidString)")
                .appending(path: "profile.json"), documents: NativeProtectedDocuments(),
            decode: NativeEurostatMortality.release)
    }

    static func instant(
        _ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0, zone: TimeZone
    ) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
            ?? .distantPast
    }
}
