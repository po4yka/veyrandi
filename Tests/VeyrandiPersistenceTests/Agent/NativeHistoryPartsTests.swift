import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

@Suite struct NativeHistoryPartsTests {
    @Test func anAdditionThatStopsIsPartlyAddedThenContinuesAndIsRemoved() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let lines = NativeAgentFixture.lines(600, account: cash)
        let first = try #require(
            try await NativeAgentFixture.stage(
                server,
                ["sources": [NativeAgentFixture.source(account: cash)], "rows": .array(Array(lines.prefix(500)))]
            ).value)
        let id = try #require(first["importId"]?.text)
        _ = try await NativeAgentFixture.stage(
            server, ["importId": .string(id), "rows": .array(Array(lines.suffix(100)))])
        _ = try await NativeAgentFixture.submit(server, id)
        let uuid = try #require(UUID(uuidString: id))
        let store = fixture.book.imports
        try await store.approve(
            uuid, decision: NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant),
            repository: fixture.repository, device: NativeAgentFixture.device)
        #expect(try await store.find(uuid)?.state == .approved)
        #expect(try await fixture.ledger().events.isEmpty)
        try await store.add(uuid, repository: fixture.repository, limit: 1)
        #expect(try await store.find(uuid)?.state == .partlyAdded)
        #expect(try await fixture.ledger().events.count == 500)

        let read = try await fixture.repository.read(spaceID: fixture.space)
        let part = try NativeLedgerJSON.decodeCommand(
            #require(try store.part(1, in: uuid)), units: read.ledger.units)
        _ = try await fixture.repository.commit(part, expectedBasis: read.basis, at: NativeAgentFixture.instant)
        #expect(try await store.find(uuid)?.state == .partlyAdded)

        try await store.add(uuid, repository: fixture.repository)
        #expect(try await store.find(uuid)?.state == .added)
        let added = try await fixture.ledger().events
        #expect(added.count == 600)
        #expect(Set(added.compactMap(\.bankImportRow)).count == 600)

        try await store.remove(
            uuid, repository: fixture.repository, device: NativeAgentFixture.device, at: NativeAgentFixture.instant)
        #expect(try await store.find(uuid)?.state == .removed)
        #expect(try await fixture.ledger().events.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        #expect(listed["imports"]?.items?.first?["state"] == "removed")
        let again = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": [NativeAgentFixture.source(account: cash)], "rows": .array(Array(lines.prefix(3)))]
            ).value)
        #expect(again["rows"]?.items?.map { $0["state"] } == ["staged", "staged", "staged"])
    }

    @Test func anApprovalNeedsAKnownSubmittedImport() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let decision = NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant)
        let unknown = await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                UUID(), decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(unknown?.code == .invalid)

        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        try await store.reject(uuid, at: NativeAgentFixture.instant)
        let rejected = await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                uuid, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(rejected?.code == .conflict)
        #expect(try await store.find(uuid)?.state == .rejected)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    @Test func anApprovalThatExcludesEverySourceIsAddedWithNoRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(3, account: cash))
        let rows = try await store.approve(
            uuid,
            decision: NativeHistoryDecision(
                state: .approved, resolvedAt: NativeAgentFixture.instant, excludedSources: ["Bank 2024"]),
            repository: fixture.repository, device: NativeAgentFixture.device)
        #expect(rows == nil)
        try await store.add(uuid, repository: fixture.repository)
        #expect(try await store.find(uuid)?.state == .added)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    @Test func aMissingPartStopsTheAdditionAndKeepsTheImportApproved() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(3, account: cash))
        try await store.approve(
            uuid, decision: NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant),
            repository: fixture.repository, device: NativeAgentFixture.device)
        try FileManager.default.removeItem(
            at: fixture.folder.appending(path: "Imports/\(uuid.uuidString)/parts/0.json"))
        let missing = await #expect(throws: NativeAgentToolError.self) {
            try await store.add(uuid, repository: fixture.repository)
        }
        #expect(missing?.code == .unavailable)
        #expect(try await store.find(uuid)?.state == .approved)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    @Test func theSummariesListEachImportOfTheBookWithItsState() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        let summaries = try await store.summaries(book: fixture.space.rawValue)
        #expect(summaries.map(\.header.id) == [uuid])
        #expect(summaries.map(\.state) == [.submitted])
        #expect(try await store.summaries(book: UUID()).isEmpty)
    }

    @Test func revocationRejectsWaitingHistoryAndPreservesAlreadyApprovedHistory() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let waiting = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        let approved = try await Self.submitted(
            fixture, rows: [NativeAgentFixture.line("other", account: cash)])
        let store = fixture.book.imports
        let decision = NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant)
        try await store.approve(
            approved, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        let grant = try fixture.grants.grant(id: fixture.grant)
        try await store.revoke(grant, proposals: fixture.proposals, at: NativeAgentFixture.instant)
        #expect(try await store.find(waiting)?.state == .rejected)
        await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                waiting, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(try await fixture.ledger().events.isEmpty)
        try await store.add(approved, repository: fixture.repository)
        #expect(try await store.find(approved)?.state == .added)
        #expect(try await fixture.ledger().events.count == 1)
    }

    @Test func approvalRefusesExpiredHistoryAndLeavesTheBookUntouched() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let waiting = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        let expiry = try fixture.grants.grant(id: fixture.grant).expiresAt
        let store = fixture.book(at: expiry).imports
        let rejection = await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                waiting, decision: .init(state: .approved, resolvedAt: expiry),
                repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(rejection?.code == .conflict)
        #expect(try await store.find(waiting)?.state == .rejected)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    private static func submitted(_ fixture: NativeAgentFixture, rows: [NativeAgentJSON]) async throws -> UUID {
        let server = fixture.historian()
        let account = try #require(rows.first?["account"])
        let staged = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": [NativeAgentFixture.source(account: account.text ?? "")], "rows": .array(rows)]
            ).value)
        let id = try #require(staged["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        return try #require(UUID(uuidString: id))
    }
}
