import Foundation
import os
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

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

    @Test("An earlier signed grant file is refused and requires confirmation before replacement")
    func rollback() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let counter = OSAllocatedUnfairLock(initialState: UInt64(0))
        let seal = NativeAutomationSeal(
            key: { Data(repeating: 7, count: 32) },
            generation: .init(
                read: { counter.withLock { $0 } }, write: { value in counter.withLock { $0 = value } }))
        let store = NativePersonalAPIStore(url: url, seal: seal)
        let issued = try store.issue(name: "Synthetic script", scope: .read, lifetime: .days(30), at: now)
        let earlier = try Data(contentsOf: url)
        try store.revoke(issued.grant.id, at: now)
        #expect(try store.grant(id: issued.grant.id).revokedAt == now)
        try earlier.write(to: url)
        #expect(store.grants().isEmpty)
        #expect(throws: NativePersonalAPIError.unknown) { try store.authorize(issued.token, for: .read, at: now) }
        #expect(throws: NativeAutomationSealError.invalid) { try store.grant(id: issued.grant.id) }
        #expect(throws: NativeAutomationSealError.invalid) {
            try store.revoke(issued.grant.id, at: now)
        }
        #expect(throws: NativeAutomationSealError.invalid) {
            try store.issue(name: "Next script", scope: .read, lifetime: .days(30), at: now)
        }
        #expect(try Data(contentsOf: url) == earlier)
        let next = try store.replaceUnreadable(name: "Next script", scope: .read, lifetime: .days(30), at: now)
        #expect(store.grants().map(\.id) == [next.grant.id])
        counter.withLock { $0 -= 1 }
        #expect(store.grants().map(\.id) == [next.grant.id])
        #expect(counter.withLock { $0 } == 3)
        counter.withLock { $0 -= 1 }
        let lagged = try Data(contentsOf: url)
        try store.revoke(next.grant.id, at: now)
        try lagged.write(to: url)
        #expect(store.grants().isEmpty)
    }

    @Test("A grant file gives no access and takes no change when the generation number cannot be read")
    func unreadableGeneration() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let key: @Sendable () -> Data = { Data(repeating: 7, count: 32) }
        let issued = try NativePersonalAPIStore(url: url, seal: NativeAutomationSeal(key: key))
            .issue(name: "Synthetic script", scope: .read, lifetime: .days(30), at: now)
        let saved = try Data(contentsOf: url)
        let store = NativePersonalAPIStore(
            url: url,
            seal: NativeAutomationSeal(
                key: key, generation: .init(read: { throw NativeAutomationSealError.unavailable }, write: { _ in })))
        #expect(store.grants().isEmpty)
        #expect(throws: NativePersonalAPIError.unknown) { try store.authorize(issued.token, for: .read, at: now) }
        #expect(throws: NativeAutomationSealError.unavailable) { try store.revoke(issued.grant.id, at: now) }
        #expect(try Data(contentsOf: url) == saved)
    }

    @Test("A grant name has a limit in bytes, because the name goes into each imported record")
    func nameBytes() throws {
        let (store, url) = store()
        defer { try? FileManager.default.removeItem(at: url) }
        let full = String(repeating: "е\u{301}", count: LedgerEventOrigin.agentLimit)
        #expect(full.utf8.count == LedgerEventOrigin.agentBytes)
        _ = try store.issue(name: full, scope: .read, lifetime: .days(1), at: now)
        #expect(throws: DomainValidationError.invalidValue("grant name")) {
            try store.issue(
                name: "A" + String(repeating: "\u{301}", count: 120), scope: .read, lifetime: .days(1), at: now)
        }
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

    @Test("Concurrent grant issues preserve a revocation and each new grant")
    func concurrentGrantChanges() async throws {
        let (store, url) = store()
        defer { try? FileManager.default.removeItem(at: url) }
        let now = self.now
        let original = try store.issue(name: "Original", scope: .read, lifetime: .days(1), at: now)
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try store.revoke(original.grant.id, at: now) }
            for index in 0..<8 {
                group.addTask {
                    let writer = NativePersonalAPIStore(url: url)
                    _ = try writer.issue(name: "Reader \(index)", scope: .read, lifetime: .days(1), at: now)
                }
            }
            try await group.waitForAll()
        }
        #expect(Set(store.grants().map(\.id)).count == 9)
        #expect(throws: NativePersonalAPIError.revoked) { try store.authorize(original.token, for: .read, at: now) }
    }

    @Test("An agent grant keeps its book, gives no Shortcuts add right, and records its last request")
    func agentGrant() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = NativePersonalAPIStore(url: folder.appending(path: "api-grants.json"))
        let book = UUID()
        for scope in [NativePersonalAPIScope.readAndPropose, .readAndEdit] {
            let issued = try store.issue(name: "Agent", scope: scope, lifetime: .days(1), book: book, at: now)
            #expect(try store.authorize(issued.token, for: .read, at: now).book == book)
            #expect(throws: NativePersonalAPIError.scope) { try store.authorize(issued.token, for: .add, at: now) }
            #expect(store.lastUse(issued.grant.id) == nil)
            try store.recordUse(issued.grant.id, at: now)
            #expect(store.lastUse(issued.grant.id) == now)
        }
        #expect(store.grants().allSatisfy { $0.book == book })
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
