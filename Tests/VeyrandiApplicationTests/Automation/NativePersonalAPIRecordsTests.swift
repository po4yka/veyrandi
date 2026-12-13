import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiPersistence

@Suite("Personal data API records and grant edge cases")
struct NativePersonalAPIRecordsTests {
    private func temporaryURL() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString)/grants.json")
    }

    private func book(_ fixture: NativeEntryFixture) throws -> LedgerBook {
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        return try setup.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant).book
    }

    @Test("Each account movement of an active record becomes one row with exact amounts and its account")
    func rowsPerMovement() throws {
        let fixture = try NativeEntryFixture()
        let rows = NativePersonalAPIRecords.rows(in: try book(fixture), from: fixture.day, through: fixture.day)
        #expect(rows.count == 3)
        #expect(Set(rows.map(\.amount)) == ["-100", "100", "-2"])
        #expect(rows.allSatisfy { $0.currency == "EUR" && $0.date == "2026-09-24" })
        let source = rows.filter { $0.account == "Source" }.map(\.amount).sorted()
        #expect(source == ["-100", "-2"])
        #expect(rows.filter { $0.account == "Destination" }.map(\.amount) == ["100"])
        #expect(rows.allSatisfy { !$0.kind.isEmpty && $0.category == nil })
        #expect(Set(rows.map(\.id)).count == 3)
    }

    @Test("A period that excludes the record date returns no rows")
    func periodBounds() throws {
        let fixture = try NativeEntryFixture()
        let ledger = try book(fixture)
        let before = try FinancialDate(year: 2026, month: 9, day: 23)
        let after = try FinancialDate(year: 2026, month: 9, day: 25)
        #expect(NativePersonalAPIRecords.rows(in: ledger, from: before, through: before).isEmpty)
        #expect(NativePersonalAPIRecords.rows(in: ledger, from: after, through: after).isEmpty)
        #expect(NativePersonalAPIRecords.rows(in: ledger, from: before, through: after).count == 3)
    }

    @Test("The JSON text has sorted keys and pads the date text")
    func jsonAndDateText() throws {
        let record = NativePersonalAPIRecord(
            id: "1", date: "2026-01-05", kind: "fee", amount: "-2", currency: "EUR", account: "A", category: nil,
            note: "n")
        let text = try #require(String(bytes: try NativePersonalAPIRecords.json([record]), encoding: .utf8))
        #expect(text.hasPrefix(#"[{"account":"A","amount":"-2""#))
        #expect(try NativePersonalAPIRecords.json([]) == Data("[]".utf8))
        #expect(NativePersonalAPIRecords.dateText(try FinancialDate(year: 2026, month: 1, day: 5)) == "2026-01-05")
    }

    @Test("A grant name that is empty after trimming is refused and nothing is written")
    func emptyNameRefused() {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = NativePersonalAPIStore(url: url)
        #expect(throws: DomainValidationError.self) {
            try store.issue(name: "   ", scope: .read, lifetime: .days(1), at: Date(timeIntervalSince1970: 0))
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test("A token with surrounding spaces still works, and grants list newest first")
    func trimmedTokenAndOrder() throws {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = NativePersonalAPIStore(url: url)
        let start = Date(timeIntervalSince1970: 1_790_208_000)
        let first = try store.issue(name: "First", scope: .read, lifetime: .days(1), at: start)
        _ = try store.issue(name: "Second", scope: .read, lifetime: .days(1), at: start.addingTimeInterval(10))
        #expect(store.grants().map(\.name) == ["Second", "First"])
        #expect(first.token.hasPrefix("vyr_"))
        #expect(try store.authorize("  \(first.token)\n", for: .read, at: start).name == "First")
    }

    @Test("A corrupt grants file reads as no grants and is not replaced, and a token expires exactly at its end")
    func corruptFileAndExpiryBoundary() throws {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = NativePersonalAPIStore(url: url)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        #expect(store.grants().isEmpty)
        let now = Date(timeIntervalSince1970: 1_790_208_000)
        #expect(throws: DecodingError.self) {
            try store.issue(name: "Edge", scope: .read, lifetime: .days(2), at: now)
        }
        #expect(try Data(contentsOf: url) == Data("not json".utf8))
        try FileManager.default.removeItem(at: url)
        let issued = try store.issue(name: "Edge", scope: .read, lifetime: .days(2), at: now)
        #expect(NativePersonalAPILifetime.days(2).seconds == 172_800)
        #expect(throws: NativePersonalAPIError.expired) {
            try store.authorize(issued.token, for: .read, at: issued.grant.expiresAt)
        }
    }

    @Test("Revoking keeps the first revocation time and leaves other grants usable")
    func revokeOnce() throws {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = NativePersonalAPIStore(url: url)
        let now = Date(timeIntervalSince1970: 1_790_208_000)
        let one = try store.issue(name: "One", scope: .read, lifetime: .days(1), at: now)
        let two = try store.issue(name: "Two", scope: .read, lifetime: .days(1), at: now.addingTimeInterval(1))
        try store.revoke(one.grant.id, at: now)
        try store.revoke(one.grant.id, at: now.addingTimeInterval(500))
        #expect(store.grants().first { $0.id == one.grant.id }?.revokedAt == now)
        #expect(try store.authorize(two.token, for: .read, at: now).name == "Two")
    }

    @Test("The standard store lives in a device-only Automation folder")
    func standardLocation() throws {
        let store = NativePersonalAPIStore.standard(seal: NativeAutomationSeal { Data(repeating: 7, count: 32) })
        let files = try #require(store?.storage as? NativePersonalGrantFiles)
        #expect(files.url.lastPathComponent == "api-grants.json")
        #expect(files.url.deletingLastPathComponent().lastPathComponent == "Automation")
        #expect(store?.seal != nil)
    }
}
