import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentWriteReceiptTests {
    @Test func replayKeepsTheOriginalRowsAndTheTrashGroupAfterRestore() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let add = NativeAgentFixture.add(NativeAgentFixture.row("3", account: unit))
        let first = try #require(try await NativeAgentFixture.call(server, "add_records", add).value)
        let refs = NativeAgentFixture.refs(try #require(first["records"]?.items))
        let trash = #"{"operationId":"\#(UUID())","reason":"Remove","records":[\#(refs)]}"#
        let removed = try #require(try await NativeAgentFixture.call(server, "trash_records", trash).value)
        let newServer = fixture.writer()
        let repeated = try #require(try await NativeAgentFixture.call(newServer, "add_records", add).value)
        #expect(repeated["status"] == "replayed")
        #expect(repeated["records"] == first["records"])
        let group = try #require(removed["trashGroup"]?.text)
        let restore = #"{"operationId":"\#(UUID())","reason":"Undo","trashGroup":"\#(group)"}"#
        _ = try #require(try await NativeAgentFixture.call(server, "restore", restore).value)
        let again = try #require(try await NativeAgentFixture.call(newServer, "trash_records", trash).value)
        #expect(again["trashGroup"] == removed["trashGroup"])
        #expect(again["records"] == removed["records"])
        #expect(try await fixture.records(server).count == 1)
    }

    @Test(arguments: [NativeAgentLevel.edit, .propose])
    func anUnchangedWriteReservesItsIdentifierWithoutChangingTheBook(level: NativeAgentLevel) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("3", day: 5, unit: unit, category: category)
        let server = fixture.writer(level: level)
        let refs = NativeAgentFixture.refs(try await fixture.records(server))
        let operation = UUID()
        let update =
            #"{"operationId":"\#(operation)","reason":"Assign","records":[\#(refs)],"#
            + #""set":{"category":"\#(category.id.rawValue.uuidString)"}}"#
        let initial = try await fixture.repository.read(spaceID: fixture.space)
        let first = try #require(try await NativeAgentFixture.call(server, "update_records", update).value)
        #expect(first["status"] == "unchanged")
        #expect(try await fixture.repository.read(spaceID: fixture.space).ledger == initial.ledger)
        #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).isEmpty)
        let clear = #"{"operationId":"\#(UUID())","reason":"Clear","records":[\#(refs)],"set":{"category":null}}"#
        _ = try #require(try await NativeAgentFixture.call(fixture.writer(), "update_records", clear).value)
        let again = try #require(
            try await NativeAgentFixture.call(fixture.writer(level: level), "update_records", update).value)
        #expect(again["status"] == "replayed")
        #expect(again["records"] == first["records"])
        let other = NativeAgentFixture.add(NativeAgentFixture.row("4", account: unit), operation: operation)
        let failure = try #require(try await NativeAgentFixture.call(server, "add_records", other).failure)
        #expect(failure["code"] == "conflict")
        #expect(try await fixture.records(server).count == 1)
    }

    @Test func reopeningAfterALostCommitReplyRecoversTheResultUntilPurge() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let owner = try await LocalIdentity(
            id: fixture.repository.read(spaceID: fixture.space).basis.principal, displayName: "Local owner")
        let url = fixture.folder.appending(path: "ledger.sqlite")
        func server(_ repository: SwiftDataLedgerRepository) -> NativeAgentServer {
            let book = NativeAgentBook(
                repository: repository, space: fixture.space, grant: fixture.grant, agent: "Laptop agent",
                device: NativeAgentFixture.device, proposals: fixture.proposals, today: { fixture.today },
                now: { NativeAgentFixture.instant })
            return fixture.server(tools: NativeAgentWriteTools.tools(book))
        }
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: owner,
            commitObserver: { if $0 == .afterSaveBeforeAcknowledgement { throw CocoaError(.fileWriteUnknown) } },
            clock: Date.init)
        let input = NativeAgentFixture.add(NativeAgentFixture.row("13", account: unit))
        let lost = try await NativeAgentFixture.call(server(interrupted), "add_records", input)
        #expect(lost.failure?["code"] == "unavailable")
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: owner, clock: Date.init)
        let recovered = try #require(try await NativeAgentFixture.call(server(reopened), "add_records", input).value)
        #expect(recovered["status"] == "replayed")
        let current = try await fixture.records(fixture.writer())
        #expect(recovered["records"]?.items == current)
        #expect(current.count == 1)
        let refs = NativeAgentFixture.refs(current)
        let trash = #"{"operationId":"\#(UUID())","reason":"Remove","records":[\#(refs)]}"#
        _ = try #require(try await NativeAgentFixture.call(server(reopened), "trash_records", trash).value)
        let afterPurge = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: owner,
            clock: { NativeAgentFixture.instant.addingTimeInterval(LifecycleState.recoveryWindow + 1) })
        let refused = try await NativeAgentFixture.call(server(afterPurge), "add_records", input)
        #expect(refused.failure?["code"] == "conflict")
        #expect(refused.failure?["items"] == ["operationId"])
        #expect(refused.failure?["message"]?.text?.contains("Use a new operationId") == true)
        #expect(try await afterPurge.read(spaceID: fixture.space).ledger.events.isEmpty)
    }

    @Test func concurrentWritesCannotBothTakeTheSameIdentifier() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("9", day: 2, unit: unit, category: category)
        let refs = NativeAgentFixture.refs(try await fixture.records(fixture.writer()))
        let operation = UUID()
        let noop =
            #"{"operationId":"\#(operation)","reason":"Assign","records":[\#(refs)],"#
            + #""set":{"category":"\#(category.id.rawValue.uuidString)"}}"#
        let add = NativeAgentFixture.add(NativeAgentFixture.row("7", account: unit), operation: operation)
        async let one = NativeAgentFixture.call(fixture.writer(), "update_records", noop)
        async let two = NativeAgentFixture.call(fixture.writer(), "add_records", add)
        let results = try await [one, two]
        #expect(results.compactMap(\.value).count == 1)
        #expect(results.compactMap { $0.failure?["code"] } == ["conflict"])
        let replay = try await NativeAgentFixture.call(fixture.writer(), "add_records", add)
        if results[1].value != nil {
            #expect(replay.value?["status"] == "replayed")
        } else {
            #expect(replay.failure?["code"] == "conflict")
        }
    }

    @Test func previewReturnsCanonicalChangesToNewAndExistingEntities() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        let listed = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"categories"}"#).value)
        guard case .object(var category)? = listed["items"]?.items?.first else { throw CocoaError(.coderInvalidValue) }
        let id = try #require(category["id"])
        let revision = try #require(category["metadata"]?["revision"]?.whole)
        category["name"] = "Food"
        let input: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Organize", "preview": true,
            "operations": [
                ["kind": "category", "value": .object(category), "revision": .integer(revision)],
                ["kind": "tag", "value": ["name": "Trip"]],
            ],
        ]
        let arguments = try #require(String(bytes: input.encoded(), encoding: .utf8))
        let result = try #require(try await NativeAgentFixture.call(server, "apply", arguments).value)
        let entities = try #require(result["entities"]?.items)
        #expect(entities.count == 2)
        let renamed = try #require(entities.first { $0["kind"] == "categories" }?["value"])
        #expect(renamed["id"] == id)
        #expect(renamed["name"] == "Food")
        #expect(renamed["metadata"]?["revision"]?.whole == revision + 1)
        let tag = try #require(entities.first { $0["kind"] == "tags" }?["value"])
        #expect(tag["name"] == "Trip")
        #expect(tag["id"]?.text.flatMap(UUID.init(uuidString:)) != nil)
        let after = try await fixture.repository.read(spaceID: fixture.space).ledger
        #expect(after.catalog.tags.isEmpty)
        #expect(after.catalog.categories.first?.name == "Groceries")
    }
}
