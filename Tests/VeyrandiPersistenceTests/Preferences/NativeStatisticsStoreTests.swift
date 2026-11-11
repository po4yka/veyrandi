import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

@Suite("Native statistics store")
struct NativeStatisticsStoreTests {
    @Test("Sources, tables, the profile, and saved facts survive a new store; a stale revision is a conflict")
    func roundTrip() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "statistics-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "statistics.sqlite")
        let retrieved = Date(timeIntervalSince1970: 1_800_000_000)
        let eurostat = try NativeStatisticalTable(
            source: .eurostat, geography: "DE", year: 2025,
            values: .deciles(["1", "2", "3", "4", "5", "6", "7", "8", "9.5"].map { try ExactDecimal($0) }),
            release: "2026-10-23", retrievedAt: retrieved)
        let geostat = try NativeStatisticalTable(
            source: .geostat, geography: "GE", year: 2025, values: .monthlyAverage(ExactDecimal("630.7")),
            release: "2025|630.7", retrievedAt: retrieved)
        let value = try NativeStatisticsPreferences(
            sources: [
                .init(source: .eurostat, geography: "DE", table: eurostat, checkedAt: retrieved),
                .init(source: .geostat, geography: "GE", table: geostat),
            ],
            profile: .init(monthlyHouseholdIncome: Money("2500.50", currency: .eur), adults: 2, children: 1),
            facts: [
                .init(
                    source: .eurostat, geography: "DE", year: 2025, release: "2026-10-23",
                    fact: .lowerIncomeShare(lower: 50, upper: 60), savedAt: retrieved),
                .init(
                    source: .geostat, geography: "GE", year: 2025, release: "2025|630.7",
                    fact: .timesAverage(ExactDecimal("1.6")), savedAt: retrieved),
            ])
        let store = try SwiftDataStatisticsStore(storeURL: url)
        let empty = try NativeStatisticsPreferences()
        #expect(try await store.read() == empty)
        let saved = try await store.save(value, expectedRevision: .initial)
        let next = try Revision.initial.advanced()
        #expect(saved.revision == next)
        let reopened = try await SwiftDataStatisticsStore(storeURL: url).read()
        #expect(reopened == saved)
        #expect(reopened.sources.count == 2 && reopened.facts.count == 2)
        await #expect(throws: DomainValidationError.conflict) {
            try await store.save(value, expectedRevision: .initial)
        }
    }
}
