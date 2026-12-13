import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

struct NativeAgentInputTests {
    @Test func aFractionalNumberIsReadAsANumberAndAWholeNumberAsAnInteger() throws {
        let value = try JSONDecoder().decode(
            NativeAgentJSON.self, from: Data(#"{"part":818000000.25,"whole":12,"large":1e30}"#.utf8))
        #expect(value["part"] == .number(818_000_000.25))
        #expect(value["whole"] == .integer(12))
        #expect(value["large"] == .number(1e30))
    }

    @Test func applyMakesANewEntityAtAnInstantWithAFractionOfASecond() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let book = fixture.book(at: NativeAgentFixture.instant.addingTimeInterval(0.25))
        let server = fixture.server(tools: NativeAgentReadTools.tools(book) + NativeAgentWriteTools.tools(book))
        let call =
            #"{"operationId":"\#(UUID())","reason":"New tag","operations":[{"kind":"tag","value":{"name":"Trip"}}]}"#
        let applied = try #require(try await NativeAgentFixture.call(server, "apply", call).value)
        #expect(applied["status"] == "committed")
        let tags = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"tags"}"#).value)
        #expect(tags["items"]?.items?.compactMap { $0["name"]?.text } == ["Trip"])
    }

    @Test func invalidPreviewAndUnknownFieldsLeaveTheLedgerAndQueueUnchanged() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let row = NativeAgentFixture.row("12.50", account: unit)
        for level in [NativeAgentLevel.edit, .propose] {
            let server = fixture.writer(level: level)
            for field in [#","preview":"true""#, #","preview":null"#, #","preveiw":true"#] {
                let call = NativeAgentFixture.add(row, extra: field)
                let result = try await NativeAgentFixture.call(server, "add_records", call)
                #expect(result.failure?["code"] == "invalid")
            }
            #expect(try await fixture.records(server).isEmpty)
            #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).isEmpty)
        }
    }

    @Test func updateRejectsTwoChangesInsteadOfApplyingOne() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("3", day: 12, unit: unit, category: category)
        let server = fixture.writer()
        let records = try await fixture.records(server)
        let arguments =
            #"{"operationId":"\#(UUID().uuidString)","reason":"Edit","records":[\#(NativeAgentFixture.refs(records))],"#
            + #""set":{"category":null,"tags":[]}}"#
        let result = try await NativeAgentFixture.call(server, "update_records", arguments)
        #expect(result.failure?["code"] == "invalid")
        #expect(try await fixture.records(server) == records)
    }
}
