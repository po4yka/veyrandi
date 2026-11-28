import Foundation
import Testing
import VeyrandiPersistence

struct NativeAgentInputTests {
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
