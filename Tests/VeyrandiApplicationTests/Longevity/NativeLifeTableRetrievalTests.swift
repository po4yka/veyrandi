import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeLifeTableRetrievalTests {
    private let store = NativeLongevityFixture.store()
    private let utc = TimeZone(identifier: "UTC") ?? .gmt
    private let now = NativeLongevityFixture.instant(2027, 4, 2, zone: TimeZone(identifier: "UTC") ?? .gmt)

    private func bundled() throws -> NativeLifeTables {
        let eurostat = try NativeEurostatMortality.release(
            data: EurostatFixture.response(year: "2024", updated: "2026-11-26T11:00:00+0100", probability: 0.012),
            retrieved: nil)
        return NativeLifeTables(tables: try NativeLongevityFixture.tables().tables + eurostat.tables)
    }

    private func decoded(_ response: Data) throws -> NativeEurostatRelease {
        try NativeEurostatMortality.release(data: response, retrieved: NativeLongevityModel.day(now, in: utc))
    }

    private func saved() throws -> NativeLongevityModel {
        var model = NativeLongevityModel(store: store, tables: try bundled())
        let invalid = model.save(
            LongevityProfile(country: "DE", birthYear: 1980, choice: .combined, source: .eurostat), now: now, zone: utc)
        #expect(invalid == nil)
        return model
    }

    private func estimate(_ model: NativeLongevityModel) throws -> LongevityEstimate {
        try model.estimate(on: FinancialDate(year: 2027, month: 4, day: 2)).get()
    }

    @Test func nationalSourceIsSavedAndSelectsItsTable() throws {
        let model = try saved()
        #expect(model.profile?.source == .eurostat)
        #expect(model.profile?.basis == .period)
        #expect(try estimate(model).table.version == "Eurostat-2024-2026-11-26")
        #expect(model.sources(for: "DE") == [.eurostat])
        #expect(model.record.count?.version == "Eurostat-2024-2026-11-26")
    }

    @Test func sourceOrBasisThatTheCountryLacksIsNotSaved() throws {
        var model = NativeLongevityModel(store: store, tables: try bundled())
        #expect(
            model.save(
                LongevityProfile(country: "DE", birthYear: 1980, choice: .combined, source: .ons), now: now, zone: utc)
                == .choice)
        #expect(
            model.save(
                LongevityProfile(country: "DE", birthYear: 1980, choice: .combined, source: .eurostat, basis: .cohort),
                now: now, zone: utc)
                == .choice)
        #expect(model.profile == nil)
    }

    @Test func newerCompleteReleaseIsStoredUsedAndRecounted() throws {
        var model = try saved()
        let before = try #require(model.record.count)
        let response = EurostatFixture.response(geos: ["DE"], probability: 0.008)
        #expect(model.retrieve(try decoded(response), now: now, zone: utc) == .updated(3))
        let table = try estimate(model).table
        #expect(table.version == "Eurostat-2025-2027-04-01")
        #expect(table.retrieved == (try FinancialDate(year: 2027, month: 4, day: 2)))
        #expect(model.record.count?.version == "Eurostat-2025-2027-04-01")
        #expect(model.record.count?.lowYears != before.lowYears)
        let relaunched = NativeLongevityModel(store: store, tables: try bundled())
        #expect(try estimate(relaunched).table.version == "Eurostat-2025-2027-04-01")
        #expect(try store.loadSnapshot()?.response == response)
    }

    @Test func sameReleaseIsCurrentAndWritesNothing() throws {
        var model = try saved()
        let response = EurostatFixture.response(year: "2024", updated: "2026-11-26T11:00:00+0100", probability: 0.012)
        #expect(model.retrieve(try decoded(response), now: now, zone: utc) == .current)
        #expect(try store.loadSnapshot() == nil)
    }

    @Test func invalidOrPartialResponseKeepsTheTableInUse() throws {
        var model = try saved()
        #expect(throws: DecodingError.self) { try decoded(Data("{\"error\":503}".utf8)) }
        #expect(try estimate(model).table.version == "Eurostat-2024-2026-11-26")
        let partial = EurostatFixture.response { indicator, _, age, geo in
            indicator == "PROBDEATH" && age == "Y3" && geo == "DE" ? .some(nil) : nil
        }
        #expect(model.retrieve(try decoded(partial), now: now, zone: utc) == .updated(3))
        let table = try estimate(model).table
        #expect(table.version == "Eurostat-2024-2026-11-26")
        #expect(table.retrieved == nil)
    }

    @Test func snapshotThatFailsValidationLeavesTheBundledTables() throws {
        _ = try saved()
        try store.saveSnapshot(
            .init(retrieved: FinancialDate(year: 2027, month: 4, day: 2), response: Data("{}".utf8)))
        let relaunched = NativeLongevityModel(store: store, tables: try bundled())
        #expect(try estimate(relaunched).table.version == "Eurostat-2024-2026-11-26")
    }

    @Test func failedSnapshotWriteKeepsTheTableInUse() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "longevity-\(UUID().uuidString)")
        try Data().write(to: folder)
        var model = NativeLongevityModel(
            store: NativeLongevityStore(
                url: folder.appending(path: "profile.json"), documents: NativeProtectedDocuments(),
                decode: NativeEurostatMortality.release), tables: try bundled())
        #expect(model.retrieve(try decoded(EurostatFixture.response(geos: ["DE"])), now: now, zone: utc) == .failed)
        #expect(model.tables.tables.allSatisfy { $0.retrieved == nil })
    }
}
