import CryptoKit
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentSkillTests {
    private static let uri = "skill://veyrandi-bookkeeping/SKILL.md"
    private static let uris = [uri, "skill://veyrandi-history-import/SKILL.md"]

    private static func meta(skills: Bool) -> String {
        let capabilities = skills ? #"{"extensions":{"io.modelcontextprotocol/skills":{}}}"# : "{}"
        return #""_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","#
            + #""io.modelcontextprotocol/clientCapabilities":\#(capabilities)}"#
    }

    private static func server() -> NativeAgentServer {
        NativeAgentServer(
            version: "test", instructions: NativeAgentGuidance.instructions,
            skills: [NativeAgentGuidance.bookkeeping, NativeAgentGuidance.historyImport], tools: []
        ) { () throws(NativeAgentRefusal) in .read }
    }

    private static func send(
        _ server: NativeAgentServer, _ method: String, skills: Bool, uri: String? = nil
    ) async throws -> NativeAgentJSON {
        let target = uri.map { #""uri":"\#($0)","# } ?? ""
        let line = #"{"jsonrpc":"2.0","id":1,"method":"\#(method)","params":{\#(target)\#(meta(skills: skills))}}"#
        let reply = try #require(await server.handle(Data(line.utf8)))
        return try JSONDecoder().decode(NativeAgentJSON.self, from: reply)
    }

    @Test func aClientWithTheSkillsExtensionGetsEachSkillWithTheSizeAndDigestOfItsFile() async throws {
        let server = Self.server()
        let discovered = try #require(try await Self.send(server, "server/discover", skills: true)["result"])
        #expect(discovered["capabilities"]?["resources"] == [:])
        #expect(discovered["capabilities"]?["extensions"]?["io.modelcontextprotocol/skills"] == [:])

        let listed = try #require(try await Self.send(server, "skills/list", skills: true)["result"])
        #expect(listed["resultType"] == "complete")
        #expect(listed["ttlMs"] == .integer(NativeAgentServer.cacheMilliseconds))
        let skills = try #require(listed["skills"]?.items)
        #expect(skills.compactMap { $0["uri"]?.text } == Self.uris)
        for (skill, name) in zip(skills, ["veyrandi-bookkeeping", "veyrandi-history-import"]) {
            let uri = try #require(skill["uri"]?.text)
            #expect(skill["frontmatter"]?["name"] == .string(name))
            #expect(skill["frontmatter"]?["description"]?.text?.isEmpty == false)
            let files = try #require(skill["resources"]?.items)
            #expect(files.count == 1)
            #expect(files.first?["uri"] == .string(uri))

            let read = try #require(try await Self.send(server, "resources/read", skills: true, uri: uri)["result"])
            let content = try #require(read["contents"]?.items?.first)
            #expect(content["uri"] == .string(uri))
            #expect(content["mimeType"] == "text/markdown")
            let bytes = Data(try #require(content["text"]?.text).utf8)
            #expect(files.first?["size"] == .integer(bytes.count))
            let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            #expect(files.first?["digest"] == .string("sha256:" + digest))
        }

        for (skill, uri) in zip(skills, Self.uris) {
            let got = try #require(try await Self.send(server, "skills/get", skills: true, uri: uri)["result"])
            #expect(got["skill"] == skill)
        }
        let listing = try #require(try await Self.send(server, "resources/list", skills: true)["result"])
        #expect(listing["resources"]?.items?.compactMap { $0["uri"]?.text } == Self.uris)
        #expect(listing["resources"]?.items?.allSatisfy { $0["description"]?.text?.isEmpty == false } == true)
        for method in ["skills/get", "resources/read"] {
            let unknown = try await Self.send(server, method, skills: true, uri: "skill://absent/SKILL.md")
            #expect(unknown["error"]?["code"] == .integer(-32602), "\(method)")
        }
    }

    @Test func aClientWithoutTheSkillsExtensionGetsTheInstructionsAndNoSkillList() async throws {
        let server = Self.server()
        let discovered = try #require(try await Self.send(server, "server/discover", skills: false)["result"])
        #expect(discovered["instructions"] == .string(NativeAgentGuidance.instructions))
        for method in ["skills/list", "skills/get"] {
            let reply = try await Self.send(server, method, skills: false, uri: Self.uri)
            #expect(reply["error"]?["code"] == .integer(-32601), "\(method)")
            #expect(reply["result"] == nil)
        }
    }

    @Test(arguments: ["2025-11-25", "2025-06-18"])
    func aLegacyHandshakeOffersTheGuidesAsResources(revision: String) async throws {
        let server = Self.server()
        func result(_ method: String, _ params: String) async throws -> NativeAgentJSON {
            let line = #"{"jsonrpc":"2.0","id":1,"method":"\#(method)","params":\#(params)}"#
            let reply = try #require(await server.handle(Data(line.utf8)))
            return try JSONDecoder().decode(NativeAgentJSON.self, from: reply)
        }
        let started = try await result(
            "initialize",
            #"{"protocolVersion":"\#(revision)","capabilities":{},"clientInfo":{"name":"test","version":"1"}}"#)
        #expect(started["result"]?["instructions"] == .string(NativeAgentGuidance.instructions))
        #expect(started["result"]?["capabilities"] == ["tools": [:], "resources": [:]])

        let listed = try #require(try await result("resources/list", "{}")["result"])
        #expect(listed["resources"]?.items?.compactMap { $0["uri"]?.text } == Self.uris)
        #expect(listed["resultType"] == nil && listed["ttlMs"] == nil && listed["cacheScope"] == nil)
        for skill in [NativeAgentGuidance.bookkeeping, NativeAgentGuidance.historyImport] {
            #expect(NativeAgentGuidance.instructions.contains(skill.uri))
            let read = try await result("resources/read", #"{"uri":"\#(skill.uri)"}"#)
            #expect(read["result"]?["contents"]?.items?.first?["text"] == .string(skill.text))
        }
        #expect(try await result("resources/templates/list", "{}")["result"] == ["resourceTemplates": []])
        let unknown = try await result("resources/read", #"{"uri":"skill://absent/SKILL.md"}"#)
        #expect(unknown["error"]?["code"] == .integer(-32002))
        for method in ["skills/list", "skills/get"] {
            let reply = try await result(method, #"{"uri":"\#(Self.uri)"}"#)
            #expect(reply["error"]?["code"] == .integer(-32601), "\(method)")
        }
    }

    @Test func theInstructionsStateEachRuleAndTheSkillNamesToolsOfTheServer() async throws {
        for rule in ["amount", "date", "transfer", "revision", "allowDuplicate", "proposed", "rejected", "data"] {
            #expect(NativeAgentGuidance.instructions.contains(rule), "\(rule)")
        }
        let rules = [
            "veyrandi-history-import", "before the opening date", "one row", "statements before messages",
            "inferred", "holds no transaction",
        ]
        for rule in rules {
            #expect(NativeAgentGuidance.instructions.contains(rule), "\(rule)")
        }
        for skill in [NativeAgentGuidance.bookkeeping, NativeAgentGuidance.historyImport] {
            #expect(skill.text.hasPrefix("---\nname: \(skill.name)\ndescription: \(skill.summary)\n---\n"))
            #expect(!skill.summary.contains(": ") && skill.summary.count <= 1_024)
        }
        let skill = NativeAgentGuidance.bookkeeping

        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let listed = try #require(
            try await Self.send(fixture.writer(), "tools/list", skills: false)["result"]?["tools"]?.items)
        let tools = Set(listed.compactMap { $0["name"]?.text })
        let named = [
            "overview", "list", "get", "search_records", "report", "plans", "capital", "proposals",
            "add_records", "update_records", "trash_records", "restore", "apply",
        ]
        for name in named {
            #expect(tools.contains(name), "\(name) is not a tool")
            #expect(
                skill.body.range(of: "\\b\(name)\\b", options: .regularExpression) != nil,
                "\(name) is not in the skill")
        }
    }
}
