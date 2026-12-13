import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeLongevityBoundaryTests {
    private static let markers = ["birthYear", "medianYears", "lowYears", "highYears", "overviewOffered", "showsCount"]

    private func saveProfile(in folder: URL) throws -> NativeLongevityStore {
        let store = NativeLongevityStore(
            url: folder.appending(path: "Longevity").appending(path: "profile.json"),
            documents: NativeProtectedDocuments(), decode: NativeEurostatMortality.release)
        var model = NativeLongevityModel(
            store: store, tables: try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release))
        let utc = try #require(DomainTimeZone.zone(for: "UTC"))
        let now = Date(timeIntervalSince1970: 1_790_208_000)
        #expect(
            model.save(LongevityProfile(country: "IS", birthYear: 1990, choice: .combined), now: now, zone: utc) == nil)
        #expect(model.count != nil)
        let stored = try Data(contentsOf: store.url)
        for marker in Self.markers { #expect(stored.range(of: Data(marker.utf8)) != nil) }
        return store
    }

    private func files(in folder: URL, except excluded: URL) throws -> [URL] {
        let entries = try #require(FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil))
        return entries.compactMap { $0 as? URL }.filter {
            !$0.hasDirectoryPath
                && $0.resolvingSymlinksInPath().deletingLastPathComponent()
                    != excluded.resolvingSymlinksInPath().deletingLastPathComponent()
        }
    }

    private func expectNoProfile(in data: Data, _ name: String) {
        for marker in Self.markers {
            #expect(data.range(of: Data(marker.utf8)) == nil, "\(name) holds \(marker)")
        }
    }

    @Test func personalBookSyncCarriesNoProfileAndNoEstimate() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        let profile = try saveProfile(in: first.directory)
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { second.remove() }
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        #expect(try await second.book().events == first.book().events)

        let envelopes = try await cloud.fetch(spaceID: records.space, after: nil).envelopes
        #expect(!envelopes.isEmpty)
        for envelope in envelopes { expectNoProfile(in: envelope.sealed, "sealed envelope") }
        let source = try files(in: first.directory, except: profile.url)
        #expect(!source.isEmpty)
        for file in source { expectNoProfile(in: try Data(contentsOf: file), file.lastPathComponent) }
        let received = try files(in: second.directory, except: profile.url)
        #expect(!received.isEmpty)
        for file in received { expectNoProfile(in: try Data(contentsOf: file), file.lastPathComponent) }

        let other = NativeLongevityStore(
            url: second.directory.appending(path: "Longevity").appending(path: "profile.json"),
            documents: NativeProtectedDocuments(), decode: NativeEurostatMortality.release)
        #expect(!FileManager.default.fileExists(atPath: other.url.path))
        let joined = NativeLongevityModel(
            store: other, tables: try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release))
        #expect(joined.profile == nil)
        #expect(joined.estimate(on: records.day) == .failure(.noProfile))
    }

    @Test func bookExportCarriesNoProfileAndNoEstimate() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        _ = try saveProfile(in: fixture.root)
        let json = try fixture.preparation.prepare(fixture.archive, format: .json)
        guard case .json(let bytes) = json.payload else {
            Issue.record("JSON changed delivery kind")
            return
        }
        #expect(bytes.range(of: Data("Synthetic delivery account".utf8)) != nil)
        expectNoProfile(in: bytes, "JSON export")
        let csv = try fixture.preparation.prepare(fixture.archive, format: .recordCSV)
        guard case .recordCSV(let rows) = csv.payload else {
            Issue.record("CSV output kind changed")
            return
        }
        expectNoProfile(in: rows, "record CSV export")
        let protected = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
        guard case .protectedBackup(let backup) = protected.payload else {
            Issue.record("Backup changed kind")
            return
        }
        let opened = try CryptoKitNativeBackupProtection().open(backup.bytes, recoveryCode: backup.recoveryCode)
        expectNoProfile(in: opened.plaintext, "protected backup")
    }
}
