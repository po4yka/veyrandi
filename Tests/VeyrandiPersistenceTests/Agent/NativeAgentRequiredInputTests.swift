import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentRequiredInputTests {
    private static func call(_ fields: String) -> String {
        #"{"operationId":"\#(UUID().uuidString)","reason":"Check","# + fields + "}"
    }

    @Test func aSetWithoutAValidChangeFailsNamesItsFieldAndChangesNoRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("3", day: 12, unit: unit)
        let server = fixture.writer()
        let records = try await fixture.records(server)
        let refs = NativeAgentFixture.refs(records)
        let cases = [
            (#"{}"#, "set"), (#"{"tags":["Trip"]}"#, "set"), (#"{"addTags":["Trip"]}"#, "set"),
            (#"{"category":"Groceries"}"#, "category"), (#"{"unit":"Cash"}"#, "unit"),
        ]
        for (set, field) in cases {
            let arguments = Self.call(#""records":[\#(refs)],"set":\#(set)"#)
            let failure = try #require(try await NativeAgentFixture.call(server, "update_records", arguments).failure)
            #expect(failure["code"] == "invalid")
            #expect(failure["items"] == .array([.string(field)]))
        }
        #expect(try await fixture.records(server) == records)
    }

    @Test func aRowWithATagOfTheBookKeepsItAndATagSearchFindsOnlyThatRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let make = Self.call(#""operations":[{"kind":"tag","value":{"name":"Trip"}}]"#)
        _ = try #require(try await NativeAgentFixture.call(server, "apply", make).value)
        let tags = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"tags"}"#).value)
        let trip = try #require(tags["items"]?.items?.first?["id"]?.text)
        let rows =
            NativeAgentFixture.row("7", day: 3, account: unit, extra: #","tags":["\#(trip)"]"#) + ","
            + NativeAgentFixture.row("8", day: 4, account: unit)
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(rows)).value)
        let tagged = try #require(
            try await NativeAgentFixture.call(server, "search_records", #"{"tag":"\#(trip)"}"#).value)
        let found = try #require(tagged["records"]?.items)
        #expect(found.count == 1)
        #expect(found.first?["tags"]?.items?.compactMap { $0["name"]?.text } == ["Trip"])
        let other = try #require(
            try await NativeAgentFixture.call(server, "search_records", #"{"tag":"\#(UUID().uuidString)"}"#).value)
        #expect(other["records"]?.items?.isEmpty == true)
    }

    @Test func aCallWithoutItsListOrItsIdentifierNamesTheField() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("3", day: 12, unit: unit)
        let server = fixture.writer()
        let before = try await fixture.records(server)
        let cases = [
            ("apply", Self.call(#""operations":[]"#), "operations"),
            ("update_records", Self.call(#""records":[],"set":{"category":null}"#), "records"),
            ("trash_records", Self.call(#""records":[{"id":"\#(UUID().uuidString)"}]"#), "records"),
            ("get", #"{"kind":"accounts"}"#, "id"),
        ]
        for (tool, arguments, field) in cases {
            let failure = try #require(try await NativeAgentFixture.call(server, tool, arguments).failure)
            #expect(failure["code"] == "invalid")
            #expect(failure["items"] == .array([.string(field)]))
        }
        let incomplete = try #require(
            try await NativeAgentFixture.call(server, "apply", Self.call(#""operations":[{"kind":"tag"}]"#)).failure)
        #expect(incomplete["code"] == "invalid")
        #expect(incomplete["items"]?.items?.first?["field"] == "kind")
        #expect(try await fixture.records(server) == before)
    }
}
