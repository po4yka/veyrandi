import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentWriteGuardTests {
    @Test func aRepeatedTransferIsADuplicateAndTheReturnTransferIsNot() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let savings = try await fixture.addAccount("Savings", currency: .eur)
        let server = fixture.writer()
        func transfer(from source: AccountUnit, to destination: AccountUnit, extra: String = "") -> String {
            let target = #","toAccount":"\#(destination.account.id.rawValue.uuidString)""#
            return NativeAgentFixture.add(
                NativeAgentFixture.row("40", account: source, kind: "transfer", extra: target + extra))
        }
        let first = try #require(
            try await NativeAgentFixture.call(server, "add_records", transfer(from: unit, to: savings)).value)
        let again = try #require(
            try await NativeAgentFixture.call(server, "add_records", transfer(from: unit, to: savings)).failure)
        #expect(again["code"] == "duplicate")
        #expect(again["items"]?.items?.count == 1)
        #expect(again["items"]?.items?.first?["row"] == 0)
        #expect(again["items"]?.items?.first?["record"] == first["records"]?.items?.first?["id"])
        #expect(try await fixture.records(server).count == 1)
        let back = try #require(
            try await NativeAgentFixture.call(server, "add_records", transfer(from: savings, to: unit)).value)
        #expect(back["status"] == "committed")
        let intended = try #require(
            try await NativeAgentFixture.call(
                server, "add_records", transfer(from: unit, to: savings, extra: #","allowDuplicate":true"#)
            ).value)
        #expect(intended["status"] == "committed")
        #expect(try await fixture.records(server).count == 3)
    }

    @Test func anEditOfThePersonStopsAStaleWriteAndAnUnrelatedChangeDoesNot() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("10", day: 1, unit: unit)
        let owner = try await LocalIdentity(
            id: fixture.repository.read(spaceID: fixture.space).basis.principal, displayName: "Local owner")
        let handle = try SwiftDataLedgerRepository(
            storeURL: fixture.folder.appending(path: "ledger.sqlite"), spaceID: fixture.space, localOwner: owner,
            clock: Date.init)
        let book = NativeAgentBook(
            repository: handle, space: fixture.space, grant: fixture.grant, agent: "Laptop agent",
            device: NativeAgentFixture.device, proposals: fixture.proposals, today: { fixture.today },
            now: { NativeAgentFixture.instant })
        let agent = fixture.server(tools: NativeAgentReadTools.tools(book) + NativeAgentWriteTools.tools(book))
        func clear(_ records: [NativeAgentJSON]) -> String {
            #"{"operationId":"\#(UUID())","reason":"Clear","records":[\#(NativeAgentFixture.refs(records))],"#
                + #""set":{"category":null}}"#
        }
        let read = try await fixture.records(agent)
        let revision = try #require(read.first?["revision"]?.whole)

        let window = try await fixture.repository.read(spaceID: fixture.space)
        let record = try #require(window.ledger.events.first)
        let edit = try NativeRecordEdit.prepare(
            .category(.init(spaceID: fixture.space, id: category.id)),
            records: [.init(spaceID: fixture.space, id: record.id)], book: window.ledger, deviceID: UUID(),
            operationID: UUID(), at: NativeAgentFixture.instant)
        _ = try await fixture.repository.commit(
            try #require(edit.command), expectedBasis: window.basis, at: NativeAgentFixture.instant)

        let stale = try #require(try await NativeAgentFixture.call(agent, "update_records", clear(read)).failure)
        #expect(stale["code"] == "conflict")
        #expect(stale["items"]?.items?.count == 1)
        #expect(stale["items"]?.items?.first?["record"] == read.first?["id"])
        let current = try await fixture.records(agent)
        #expect(stale["items"]?.items?.first?["revision"] == current.first?["revision"])
        #expect(current.first?["revision"]?.whole != revision)
        #expect(current.first?["parts"]?.items?.first?["categories"]?.items?.first?["categoryName"] == "Groceries")

        try await fixture.expense("7", day: 2, unit: unit)
        let changed = try #require(try await NativeAgentFixture.call(agent, "update_records", clear(current)).value)
        #expect(changed["status"] == "committed")
        let after = try await fixture.records(agent)
        #expect(after.count == 2)
        #expect(after.allSatisfy { $0["parts"]?.items?.first?["categories"]?.items?.isEmpty != false })
    }
}
