import Foundation
import Testing
import VeyrandiApplication
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentServerTests {
    private static let modern =
        #""_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","#
        + #""io.modelcontextprotocol/clientCapabilities":{}}"#

    private static func tool(
        _ name: String, level: NativeAgentLevel, effect: NativeAgentEffect
    ) -> NativeAgentTool {
        NativeAgentTool(
            name: name, title: name, summary: "Test tool", level: level, effect: effect,
            input: ["type": "object"], output: ["type": "object"]
        ) { (arguments, _) throws(NativeAgentToolError) in
            if arguments["fail"] == true { throw NativeAgentToolError(.conflict, "Stale", items: ["record-1"]) }
            return ["echo": arguments["value"] ?? .null]
        }
    }

    private static func server(
        level: NativeAgentLevel = .edit, refusal: String? = nil
    ) -> NativeAgentServer {
        NativeAgentServer(
            version: "test", instructions: "Amounts are decimal strings.",
            tools: [
                tool("overview", level: .read, effect: .read),
                tool("add_records", level: .propose, effect: .additive),
                tool("trash_records", level: .propose, effect: .destructive),
            ]
        ) { () throws(NativeAgentRefusal) in
            if let refusal { throw NativeAgentRefusal(reason: refusal) }
            return level
        }
    }

    private static func send(_ server: NativeAgentServer, _ line: String) async throws -> NativeAgentJSON {
        let reply = try #require(await server.handle(Data(line.utf8)))
        #expect(!reply.contains(UInt8(ascii: "\n")))
        return try JSONDecoder().decode(NativeAgentJSON.self, from: reply)
    }

    @Test func aStatelessToolListNeedsNoHandshake() async throws {
        let reply = try await Self.send(
            Self.server(), #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{\#(Self.modern)}}"#)
        let result = try #require(reply["result"])
        #expect(result["resultType"] == "complete")
        #expect(result["ttlMs"] == .integer(NativeAgentServer.cacheMilliseconds))
        #expect(result["cacheScope"] == "private")
        guard case .array(let tools)? = result["tools"] else {
            Issue.record("tools")
            return
        }
        #expect(tools.compactMap { $0["name"]?.text } == ["overview", "add_records", "trash_records"])
    }

    @Test func aLegacyHandshakeServesToolsWithoutModernFields() async throws {
        let server = Self.server()
        let started = try await Self.send(
            server,
            #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25"}}"#)
        #expect(started["result"]?["protocolVersion"] == "2025-11-25")
        #expect(started["result"]?["instructions"] == "Amounts are decimal strings.")
        #expect(await server.handle(Data(#"{"jsonrpc":"2.0","method":"notifications/initialized"}"#.utf8)) == nil)
        let listed = try await Self.send(server, #"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#)
        #expect(listed["result"]?["tools"] != nil)
        #expect(listed["result"]?["resultType"] == nil)
        let ping = try await Self.send(server, #"{"jsonrpc":"2.0","id":3,"method":"ping"}"#)
        #expect(ping["result"] == [:])
        let repeated = try await Self.send(
            server, #"{"jsonrpc":"2.0","id":4,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}"#)
        #expect(repeated["result"]?["protocolVersion"] == "2025-06-18")
    }

    @Test func aHandshakeAnswersWithTheRequestedRevisionWhenTheServerHasIt() async throws {
        let cases = [("2025-06-18", "2025-06-18"), ("2025-11-25", "2025-11-25"), ("2024-11-05", "2025-11-25")]
        for (requested, answered) in cases {
            let server = Self.server()
            let line =
                #"{"jsonrpc":"2.0","id":0,"method":"initialize","params":{"protocolVersion":"\#(requested)","#
                + #""capabilities":{},"clientInfo":{"name":"test","version":"1"}}}"#
            let started = try await Self.send(server, line)
            #expect(started["result"]?["protocolVersion"] == .string(answered))
            let listed = try await Self.send(server, #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#)
            #expect(listed["result"]?["tools"]?.items?.count == 3)
        }
        let missing = try await Self.send(
            Self.server(), #"{"jsonrpc":"2.0","id":0,"method":"initialize","params":{}}"#)
        #expect(missing["result"]?["protocolVersion"] == "2025-11-25")
    }

    @Test func anUnsupportedRevisionNamesTheSupportedOnes() async throws {
        let line =
            #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{"_meta":{"#
            + #""io.modelcontextprotocol/protocolVersion":"1900-01-01","#
            + #""io.modelcontextprotocol/clientCapabilities":{}}}}"#
        let reply = try await Self.send(Self.server(), line)
        #expect(reply["error"]?["code"] == .integer(-32022))
        #expect(reply["error"]?["data"]?["supported"] == ["2026-07-28", "2025-11-25", "2025-06-18"])
        #expect(reply["error"]?["data"]?["requested"] == "1900-01-01")
        #expect(reply["result"] == nil)
    }

    @Test func aRequestWithoutRevisionAndHandshakeFails() async throws {
        let reply = try await Self.send(Self.server(), #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#)
        #expect(reply["error"]?["code"] == .integer(-32602))
        let partial =
            #"{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{"_meta":{"#
            + #""io.modelcontextprotocol/protocolVersion":"2026-07-28"}}}"#
        #expect(try await Self.send(Self.server(), partial)["error"]?["code"] == .integer(-32602))
    }

    @Test func discoverNamesRevisionsCapabilitiesAndInstructions() async throws {
        let reply = try await Self.send(
            Self.server(), #"{"jsonrpc":"2.0","id":"a","method":"server/discover","params":{\#(Self.modern)}}"#)
        let result = try #require(reply["result"])
        #expect(reply["id"] == "a")
        #expect(result["supportedVersions"] == ["2026-07-28", "2025-11-25", "2025-06-18"])
        #expect(result["capabilities"]?["tools"] == [:])
        #expect(result["instructions"] == "Amounts are decimal strings.")
        #expect(result["_meta"]?["io.modelcontextprotocol/serverInfo"]?["name"] == "veyrandi")
        #expect(result["resultType"] == "complete")
        #expect(result["cacheScope"] == "private")
    }

    @Test func notificationsAndClientResponsesGetNoReply() async {
        let server = Self.server()
        let cancelled = #"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":1}}"#
        #expect(await server.handle(Data(cancelled.utf8)) == nil)
        #expect(await server.handle(Data(#"{"jsonrpc":"2.0","id":4,"result":{}}"#.utf8)) == nil)
    }

    @Test func malformedAndUnknownRequestsFailWithProtocolCodes() async throws {
        let server = Self.server()
        #expect(try await Self.send(server, "not json")["error"]?["code"] == .integer(-32700))
        #expect(try await Self.send(server, "[]")["error"]?["code"] == .integer(-32600))
        #expect(try await Self.send(server, #"{"jsonrpc":"2.0","id":1}"#)["error"]?["code"] == .integer(-32600))
        let unknown = #"{"jsonrpc":"2.0","id":2,"method":"resources/list","params":{\#(Self.modern)}}"#
        #expect(try await Self.send(server, unknown)["error"]?["code"] == .integer(-32601))
        let tool = #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"missing",\#(Self.modern)}}"#
        #expect(try await Self.send(server, tool)["error"]?["code"] == .integer(-32602))
    }

    @Test func invalidProtocolFieldsCannotCallATool() async throws {
        let server = Self.server()
        let request = #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"overview",\#(Self.modern)}}"#
        let cases = [
            (request.replacingOccurrences(of: #""id":1"#, with: #""id":true"#), -32600),
            (request.replacingOccurrences(of: "{}", with: "42"), -32602),
            (request.replacingOccurrences(of: #""name""#, with: #""arguments":null,"name""#), -32602),
        ]
        for (line, code) in cases {
            let reply = try await Self.send(server, line)
            #expect(reply["error"]?["code"] == .integer(code))
            #expect(reply["result"] == nil)
        }
    }

    @Test(arguments: ["2025-06-18", "2025-11-25"], [NativeAgentLevel.propose, .edit])
    func malformedCapabilitiesCannotCommitOrPropose(revision: String, level: NativeAgentLevel) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: level)
        let start = #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"\#(revision)"}}"#
        #expect(try await Self.send(server, start)["result"]?["protocolVersion"] == .string(revision))
        let arguments = NativeAgentFixture.add(NativeAgentFixture.row("10", account: unit))
        let request =
            #"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"add_records","#
            + #""arguments":\#(arguments),"_meta":{"io.modelcontextprotocol/clientCapabilities":42}}}"#
        let reply = try await Self.send(server, request)
        #expect(reply["error"]?["code"] == .integer(-32602))
        #expect(reply["result"] == nil)
        #expect(try await fixture.records(server).isEmpty)
        #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).isEmpty)
        let retry =
            #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"add_records","#
            + #""arguments":\#(arguments)}}"#
        let valid = try await Self.send(server, retry)
        let status: NativeAgentJSON = level == .edit ? "committed" : "proposed"
        #expect(valid["result"]?["structuredContent"]?["status"] == status)
    }

    @Test func invalidRequestsKeepTheirIdentifierAndClientRepliesStaySilent() async throws {
        let server = Self.server()
        for field in [#""error":null"#, #""result":{}"#] {
            let line = #"{"jsonrpc":"2.0","id":"abc","method":"tools/list",\#(field),"params":{\#(Self.modern)}}"#
            let invalid = try await Self.send(server, line)
            #expect(invalid["id"] == "abc")
            #expect(invalid["error"]?["code"] == .integer(-32600))
            let response = #"{"jsonrpc":"2.0","id":"abc",\#(field)}"#
            #expect(await server.handle(Data(response.utf8)) == nil)
        }
        for line in [
            #"{"jsonrpc":"2.0","id":12}"#, #"{"jsonrpc":"2.0","id":12,"method":1}"#,
            #"{"jsonrpc":"1.0","id":12,"method":"ping"}"#,
        ] {
            let invalid = try await Self.send(server, line)
            #expect(invalid["id"] == 12)
            #expect(invalid["error"]?["code"] == .integer(-32600))
        }
    }

    @Test(arguments: ["2025-06-18", "2025-11-25"])
    func aFailedHandshakeLeavesThePreviousSessionActive(revision: String) async throws {
        let server = Self.server()
        let start = #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"\#(revision)"}}"#
        let invalid = #"{"jsonrpc":"2.0","id":2,"method":"initialize","params":{"capabilities":42}}"#
        let list = #"{"jsonrpc":"2.0","id":3,"method":"tools/list"}"#
        #expect(try await Self.send(server, invalid)["error"]?["code"] == .integer(-32602))
        #expect(try await Self.send(server, list)["error"]?["code"] == .integer(-32602))
        #expect(try await Self.send(server, start)["result"]?["protocolVersion"] == .string(revision))
        #expect(try await Self.send(server, invalid)["error"]?["code"] == .integer(-32602))
        #expect(try await Self.send(server, list)["result"]?["tools"]?.items?.count == 3)
        #expect(try await Self.send(server, #"{"jsonrpc":"2.0","id":4,"method":"ping"}"#)["result"] == [:])
    }

    @Test func aRefusedGrantGetsItsReasonAndNoData() async throws {
        let server = Self.server(refusal: "revoked")
        for method in ["server/discover", "tools/list", "initialize"] {
            let reply = try await Self.send(
                server, #"{"jsonrpc":"2.0","id":1,"method":"\#(method)","params":{\#(Self.modern)}}"#)
            #expect(reply["error"]?["data"]?["reason"] == "revoked")
            #expect(reply["result"] == nil)
        }
    }

    @Test func aRefusalMessageNamesTheCauseAndTheNextStep() async throws {
        let cases = [
            ("token-absent", "has no Veyrandi token", "Make a new token in Agent access"),
            ("token-expired", "expired", "Make a new token in Agent access"),
            ("token-revoked", "was revoked", "Make a new token in Agent access"),
            ("token-unknown", "did not find this token", "Unlock the Mac and restart this connection"),
            ("book-absent", "is not on this Mac", "Open the book in Veyrandi"),
            ("book-store", "could not open its books", "restart this connection"),
            ("usage-not-recorded", "could not record the use", "Unlock the Mac and send the request again"),
        ]
        for (reason, cause, step) in cases {
            let reply = try await Self.send(
                Self.server(refusal: reason),
                #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{\#(Self.modern)}}"#)
            let message = try #require(reply["error"]?["message"]?.text)
            #expect(message.contains(cause) && message.contains(step), "\(reason)")
            #expect(reply["error"]?["data"]?["reason"] == .string(reason))
        }
    }

    @Test func theToolListIsStableAndFollowsTheLevel() async throws {
        let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{\#(Self.modern)}}"#
        let edit = Self.server(level: .edit)
        #expect(try await Self.send(edit, line) == Self.send(edit, line))
        let read = try await Self.send(Self.server(level: .read), line)
        guard case .array(let tools)? = read["result"]?["tools"] else {
            Issue.record("tools")
            return
        }
        #expect(tools.compactMap { $0["name"]?.text } == ["overview"])
        #expect(try await Self.send(Self.server(level: .propose), line) == Self.send(edit, line))
    }

    @Test func annotationsFollowTheEffectOfATool() async throws {
        let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{\#(Self.modern)}}"#
        guard case .array(let tools)? = try await Self.send(Self.server(), line)["result"]?["tools"] else {
            Issue.record("tools")
            return
        }
        let notes = Dictionary(
            tools.compactMap { tool -> (String, NativeAgentJSON)? in
                guard let name = tool["name"]?.text, let notes = tool["annotations"] else { return nil }
                return (name, notes)
            }, uniquingKeysWith: { first, _ in first })
        #expect(notes["overview"]?["readOnlyHint"] == true)
        #expect(notes["add_records"]?["readOnlyHint"] == false)
        #expect(notes["add_records"]?["destructiveHint"] == false)
        #expect(notes["add_records"]?["idempotentHint"] == true)
        #expect(notes["trash_records"]?["destructiveHint"] == true)
        #expect(tools.allSatisfy { $0["annotations"]?["openWorldHint"] == false })
        #expect(tools.allSatisfy { $0["inputSchema"] != nil && $0["outputSchema"] != nil })
    }

    @Test func aToolCallReturnsStructuredContentAndTheSameJSONAsText() async throws {
        let line =
            #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"overview","#
            + #""arguments":{"value":"12.50"},\#(Self.modern)}}"#
        let result = try #require(try await Self.send(Self.server(), line)["result"])
        #expect(result["isError"] == false)
        #expect(result["resultType"] == "complete")
        #expect(result["ttlMs"] == nil)
        #expect(result["structuredContent"] == ["echo": "12.50"])
        guard case .array(let content)? = result["content"], let text = content.first?["text"]?.text else {
            Issue.record("content")
            return
        }
        #expect(try JSONDecoder().decode(NativeAgentJSON.self, from: Data(text.utf8)) == ["echo": "12.50"])
    }

    @Test func aToolFailureIsAResultThatNamesItsCode() async throws {
        let line =
            #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"add_records","#
            + #""arguments":{"fail":true},\#(Self.modern)}}"#
        let result = try #require(try await Self.send(Self.server(), line)["result"])
        #expect(result["isError"] == true)
        #expect(result["structuredContent"] == nil)
        guard case .array(let content)? = result["content"], let text = content.first?["text"]?.text else {
            Issue.record("content")
            return
        }
        let failure = try JSONDecoder().decode(NativeAgentJSON.self, from: Data(text.utf8))
        #expect(failure["code"] == "conflict")
        #expect(failure["items"] == ["record-1"])
    }

    @Test func aToolAboveTheLevelIsForbiddenAndNotCalled() async throws {
        let line =
            #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"add_records","#
            + #""arguments":{"value":"1"},\#(Self.modern)}}"#
        let result = try #require(try await Self.send(Self.server(level: .read), line)["result"])
        #expect(result["isError"] == true)
        guard case .array(let content)? = result["content"], let text = content.first?["text"]?.text else {
            Issue.record("content")
            return
        }
        #expect(try JSONDecoder().decode(NativeAgentJSON.self, from: Data(text.utf8))["code"] == "forbidden")
    }

    @Test func aLongFailureMessageIsCut() {
        let failure = NativeAgentToolError(.invalid, String(repeating: "x", count: 5_000))
        #expect(failure.message.count == NativeAgentToolError.messageLimit)
    }
}
