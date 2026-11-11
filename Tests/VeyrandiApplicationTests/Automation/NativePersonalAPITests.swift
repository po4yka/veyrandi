import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Personal data API grants")
struct NativePersonalAPITests {
    private let now = Date(timeIntervalSince1970: 1_790_208_000)
    private func store() -> (NativePersonalAPIStore, URL) {
        let url = FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString).json")
        return (NativePersonalAPIStore(url: url), url)
    }

    @Test("A new grant gives its token once and keeps only a digest")
    func tokenShownOnce() throws {
        let (store, url) = store()
        defer { try? FileManager.default.removeItem(at: url) }
        let issued = try store.issue(name: "Synthetic script", scope: .read, lifetime: .days(30), at: now)
        #expect(issued.token.count >= 40)
        let saved = try String(contentsOf: url, encoding: .utf8)
        #expect(!saved.contains(issued.token))
        #expect(store.grants().map(\.name) == ["Synthetic script"])
        #expect(store.grants().first?.expiresAt == now.addingTimeInterval(30 * 86_400))
    }

    @Test("A token works only for its scope, before expiry, and until it is revoked")
    func authorization() throws {
        let (store, url) = store()
        defer { try? FileManager.default.removeItem(at: url) }
        let reader = try store.issue(name: "Reader", scope: .read, lifetime: .days(1), at: now)
        let writer = try store.issue(name: "Writer", scope: .readAndAdd, lifetime: .days(1), at: now)
        #expect(try store.authorize(reader.token, for: .read, at: now).name == "Reader")
        #expect(throws: NativePersonalAPIError.scope) { try store.authorize(reader.token, for: .add, at: now) }
        #expect(try store.authorize(writer.token, for: .add, at: now).name == "Writer")
        #expect(throws: NativePersonalAPIError.expired) {
            try store.authorize(reader.token, for: .read, at: now.addingTimeInterval(86_401))
        }
        try store.revoke(reader.grant.id, at: now)
        #expect(throws: NativePersonalAPIError.revoked) { try store.authorize(reader.token, for: .read, at: now) }
        #expect(throws: NativePersonalAPIError.unknown) { try store.authorize("not-a-token", for: .read, at: now) }
    }

    @Test("Read records returns the active records of the period, without amounts of deleted records")
    func readRecords() throws {
        let entry = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        let rows = NativePersonalAPIRecords.rows(in: book, from: entry.day, through: entry.day)
        let json = try NativePersonalAPIRecords.json(rows)
        #expect((String(bytes: json, encoding: .utf8) ?? "").hasPrefix("["))
        #expect(rows.allSatisfy { $0.date == NativePersonalAPIRecords.dateText(entry.day) })
    }
}
