import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentWriteBoundaryTests {
    @Test func invalidBatchReferencesLeaveEveryRecordActive() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("8", day: 5, unit: unit)
        let server = fixture.writer()
        let records = try await fixture.records(server)
        let reference = NativeAgentFixture.refs(records)
        let unknown = UUID().uuidString
        for refs in ["", reference + ",{}", reference + #",{"id":"\#(unknown)","revision":1}"#] {
            let input = NativeAgentFixture.add(refs)
            let response = try await NativeAgentFixture.call(server, "trash_records", input)
            #expect(response.failure?["code"] == "invalid")
            if refs.contains(unknown) { #expect(response.failure?["items"] == [.string(unknown)]) }
        }
        let restore = #"{"operationId":"\#(UUID())","reason":"Restore","trashGroup":"\#(unknown)"}"#
        let response = try await NativeAgentFixture.call(server, "restore", restore)
        #expect(response.failure?["items"] == ["trashGroup"])
        #expect(try await fixture.records(server) == records)
        #expect(try await fixture.repository.read(spaceID: fixture.space).ledger.trash.isEmpty)
    }

    @Test func aPreviewOfTagAndAccountEditsMatchesTheCommittedRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let destination = try await fixture.addAccount("Savings", currency: .eur)
        try await fixture.expense("4", day: 2, unit: unit)
        let server = fixture.writer()
        let tag = UUID().uuidString
        let create =
            #"{"operationId":"\#(UUID())","reason":"Tag","operations":["#
            + #"{"kind":"tag","value":{"id":"\#(tag)","name":"Receipts"}}]}"#
        let created = try await NativeAgentFixture.call(server, "apply", create)
        #expect(created.value?["status"] == "committed")
        let cases = [#"{"addTags":["\#(tag)"]}"#, #"{"tags":[]}"#, #"{"unit":"\#(destination.id.rawValue)"}"#]
        for set in cases {
            let before = try await fixture.records(server)
            let refs = NativeAgentFixture.refs(before)
            let operation = UUID()
            let preview = NativeAgentFixture.add(refs, operation: operation, extra: #","set":\#(set),"preview":true"#)
            let input = NativeAgentFixture.add(refs, operation: operation, extra: #","set":\#(set)"#)
            let predicted = try #require(try await NativeAgentFixture.call(server, "update_records", preview).value)
            #expect(predicted["status"] == "preview")
            #expect(try await fixture.records(server) == before)
            let saved = try #require(try await NativeAgentFixture.call(server, "update_records", input).value)
            #expect(saved["status"] == "committed")
            #expect(saved["records"] == predicted["records"])
            let record = try #require(saved["records"]?.items?.first)
            if set.contains("addTags") {
                #expect(record["tags"]?.items?.first?["id"] == .string(tag))
            } else if set.contains("tags") {
                #expect(record["tags"] == [])
            } else {
                #expect(record["movements"]?.items?.first?["unit"] == .string(destination.id.rawValue.uuidString))
            }
        }
    }

    @Test func invalidTransferAndClassificationFieldsIdentifyTheRowAndLeaveNoProposal() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel", currency: .usd)
        let destination = #","toAccount":"\#(dollars.account.id.rawValue)""#
        let cases = [
            ("transfer", destination + #","received":"bad""#, "received"),
            ("transfer", destination + #","received":"8","rate":"bad""#, "rate"),
            ("expense", #","category":"unknown""#, "category"),
            ("expense", #","counterparty":"unknown""#, "counterparty"),
            ("expense", #","tags":["unknown"]"#, "tags"),
        ]
        let server = fixture.writer(level: .propose)
        for (kind, extra, field) in cases {
            let row = NativeAgentFixture.row("5", account: unit, kind: kind, extra: extra)
            let input = NativeAgentFixture.add(NativeAgentFixture.row("2", account: unit) + "," + row)
            let response = try await NativeAgentFixture.call(server, "add_records", input)
            let failure = try #require(response.failure)
            #expect(failure["code"] == "invalid")
            #expect(failure["items"]?.items?.first?["row"] == 1)
            #expect(failure["items"]?.items?.first?["field"] == .string(field))
        }
        #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).isEmpty)
        #expect(try await fixture.records(server).isEmpty)
    }

    @Test func anUnchangedPreviewDoesNotClaimTheNextWriteIdentifier() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("9", day: 1, unit: unit, category: category)
        let server = fixture.writer()
        let records = try await fixture.records(server)
        let refs = NativeAgentFixture.refs(records)
        let operation = UUID()
        let set = #","set":{"category":"\#(category.id.rawValue)"},"preview":true"#
        let unchanged = NativeAgentFixture.add(refs, operation: operation, extra: set)
        let preview = try #require(try await NativeAgentFixture.call(server, "update_records", unchanged).value)
        #expect(preview["status"] == "preview")
        #expect(preview["records"] == [])
        let removal = NativeAgentFixture.add(refs, operation: operation, extra: #","preview":true"#)
        let trash = try #require(try await NativeAgentFixture.call(server, "trash_records", removal).value)
        #expect(trash["trashGroup"]?.text.flatMap(UUID.init(uuidString:)) != nil)
        #expect(try await fixture.records(server) == records)
        #expect(try await fixture.repository.read(spaceID: fixture.space).ledger.trash.isEmpty)
        let add = NativeAgentFixture.add(NativeAgentFixture.row("10", account: unit), operation: operation)
        let committed = try await NativeAgentFixture.call(server, "add_records", add)
        #expect(committed.value?["status"] == "committed")
        #expect(try await fixture.records(server).count == 2)
    }

    @Test func anUnreadableReceiptOrQueueStopsAWriteBeforeCommit() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let operation = UUID()
        let files = fixture.folder.appending(path: "AgentOperations").appending(path: fixture.space.rawValue.uuidString)
        try FileManager.default.createDirectory(at: files, withIntermediateDirectories: true)
        let receipt = files.appending(path: "\(operation).json")
        try Data("{".utf8).write(to: receipt)
        let input = NativeAgentFixture.add(NativeAgentFixture.row("7", account: unit), operation: operation)
        let unreadable = try await NativeAgentFixture.call(server, "add_records", input)
        #expect(unreadable.failure?["code"] == "unavailable")
        #expect(try await fixture.records(server).isEmpty)
        try FileManager.default.removeItem(at: receipt)
        let queue = fixture.folder.appending(path: "Proposals")
        try FileManager.default.createDirectory(at: queue, withIntermediateDirectories: true)
        let file = queue.appending(path: "\(operation).json")
        try Data("{".utf8).write(to: file)
        let blocked = try await NativeAgentFixture.call(server, "add_records", input)
        #expect(blocked.failure?["code"] == "unavailable")
        #expect(try await fixture.records(server).isEmpty)
        try FileManager.default.removeItem(at: file)
        let retried = try await NativeAgentFixture.call(server, "add_records", input)
        #expect(retried.value?["status"] == "committed")
        #expect(try await fixture.records(server).count == 1)
    }
}
