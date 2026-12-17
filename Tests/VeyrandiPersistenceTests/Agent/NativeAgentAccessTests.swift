import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentAccessTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let book = UUID()

    private static func store() throws -> (NativePersonalAPIStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return (NativePersonalAPIStore(url: folder.appending(path: "api-grants.json")), folder)
    }

    private static func reason(_ body: () throws(NativeAgentRefusal) -> Void) -> String? {
        do {
            try body()
            return nil
        } catch {
            return error.reason
        }
    }

    @Test func eachGrantLevelGivesItsAgentLevel() throws {
        let (store, folder) = try Self.store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let expected: [(NativePersonalAPIScope, NativeAgentLevel)] = [
            (.read, .read), (.readAndAdd, .read), (.readAndPropose, .propose), (.readAndEdit, .edit),
        ]
        for (scope, level) in expected {
            let issued = try store.issue(
                name: "Synthetic agent", scope: scope, lifetime: .days(1), book: Self.book, at: Self.now)
            let access = NativeAgentAccess(store: store, token: issued.token) { Self.now }
            #expect(try access.level(serving: Self.book) == level)
            #expect(issued.grant.book == Self.book)
        }
    }

    @Test func anAbsentUnknownExpiredOrRevokedTokenIsRefusedWithItsReason() throws {
        let (store, folder) = try Self.store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let issued = try store.issue(
            name: "Synthetic agent", scope: .readAndEdit, lifetime: .days(1), book: Self.book, at: Self.now)
        for token in [nil, "", "  \n"] {
            let access = NativeAgentAccess(store: store, token: token) { Self.now }
            #expect(
                Self.reason { () throws(NativeAgentRefusal) in _ = try access.level(serving: Self.book) }
                    == "token-absent")
        }
        let unknown = NativeAgentAccess(store: store, token: "vyr_unknown") { Self.now }
        #expect(Self.reason { () throws(NativeAgentRefusal) in _ = try unknown.grant() } == "token-unknown")
        let later = NativeAgentAccess(store: store, token: issued.token) { Self.now.addingTimeInterval(86_400) }
        #expect(Self.reason { () throws(NativeAgentRefusal) in _ = try later.grant() } == "token-expired")
        try store.revoke(issued.grant.id, at: Self.now)
        let revoked = NativeAgentAccess(store: store, token: issued.token) { Self.now }
        #expect(Self.reason { () throws(NativeAgentRefusal) in _ = try revoked.grant() } == "token-revoked")
    }

    @Test func aGrantOfAnotherBookOrOfNoBookIsRefused() throws {
        let (store, folder) = try Self.store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let bound = try store.issue(
            name: "Synthetic agent", scope: .readAndEdit, lifetime: .days(1), book: UUID(), at: Self.now)
        let unbound = try store.issue(name: "Shortcut", scope: .read, lifetime: .days(1), at: Self.now)
        for token in [bound.token, unbound.token] {
            let access = NativeAgentAccess(store: store, token: token) { Self.now }
            #expect(
                Self.reason { () throws(NativeAgentRefusal) in _ = try access.level(serving: Self.book) }
                    == "book-absent")
        }
    }

    @Test func anOpenServerRefusesRequestsAfterTheGrantedBookIsDeleted() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let store = NativePersonalAPIStore(url: fixture.disk.directory.appending(path: "grants.json"))
        let book = fixture.source.basis.spaceID.rawValue
        let issued = try store.issue(name: "Agent", scope: .read, lifetime: .days(1), book: book, at: Self.now)
        let access = NativeAgentAccess(store: store, token: issued.token) { Self.now }
        let server = NativeAgentServer(version: "test", instructions: "", tools: []) {
            () async throws(NativeAgentRefusal) in try await access.level(serving: book, in: registry)
        }
        let ping = Data(#"{"jsonrpc":"2.0","id":2,"method":"ping"}"#.utf8)
        _ = await server.handle(Data(#"{"jsonrpc":"2.0","id":1,"method":"initialize"}"#.utf8))
        let first = try #require(await server.handle(ping))
        #expect(try JSONDecoder().decode(NativeAgentJSON.self, from: first)["result"] != nil)
        let writer = try fixture.registry()
        let review = try await writer.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        _ = try await writer.delete(review, at: Self.now)
        let next = try #require(await server.handle(ping))
        let denial = try JSONDecoder().decode(NativeAgentJSON.self, from: next)
        #expect(denial["error"]?["data"]?["reason"] == "book-absent")
    }

    @Test func eachRequestRecordsItsTimeAndLeavesTheGrantFileAlone() throws {
        let (store, folder) = try Self.store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let issued = try store.issue(
            name: "Synthetic agent", scope: .read, lifetime: .days(1), book: Self.book, at: Self.now)
        #expect(store.lastUse(issued.grant.id) == nil)
        let grants = try Data(contentsOf: folder.appending(path: "api-grants.json"))
        let moment = Self.now.addingTimeInterval(120)
        _ = try NativeAgentAccess(store: store, token: issued.token) { moment }.level(serving: Self.book)
        #expect(store.lastUse(issued.grant.id) == moment)
        #expect(try Data(contentsOf: folder.appending(path: "api-grants.json")) == grants)
    }

    @Test(arguments: ["2025-06-18", "2025-11-25"])
    func aRevokedHandshakeCannotUseToolsOrBuiltInMethods(revision: String) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let issued = try fixture.grants.issue(
            name: "Revocation", scope: .read, lifetime: .days(1), book: fixture.space.rawValue, at: Self.now)
        let access = NativeAgentAccess(store: fixture.grants, token: issued.token) { Self.now }
        let server = NativeAgentServer(
            version: "test", instructions: "", skills: [NativeAgentGuidance.bookkeeping],
            tools: NativeAgentReadTools.tools(fixture.book)
        ) { () throws(NativeAgentRefusal) in try access.level(serving: fixture.space.rawValue) }

        func send(_ method: String, _ params: NativeAgentJSON = [:]) async throws -> NativeAgentJSON {
            let request: NativeAgentJSON = [
                "jsonrpc": "2.0", "id": 1, "method": .string(method), "params": params,
            ]
            let data = try #require(await server.handle(try request.encoded()))
            return try JSONDecoder().decode(NativeAgentJSON.self, from: data)
        }
        #expect(try await send("initialize", ["protocolVersion": .string(revision)])["result"] != nil)
        let requests: [(String, NativeAgentJSON)] = [
            ("tools/list", [:]), ("tools/call", ["name": "overview"]), ("ping", [:]),
            ("resources/list", [:]), ("resources/read", ["uri": .string(NativeAgentGuidance.bookkeeping.uri)]),
        ]
        for (method, params) in requests {
            #expect(try await send(method, params)["result"] != nil)
        }
        try fixture.grants.revoke(issued.grant.id, at: Self.now)
        for (method, params) in requests {
            let reply = try await send(method, params)
            #expect(reply["error"]?["data"]?["reason"] == "token-revoked")
            #expect(reply["result"] == nil)
        }
    }

    @Test func aRevocationDuringAgentRequestsStays() async throws {
        let (store, folder) = try Self.store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let issued = try store.issue(
            name: "Synthetic agent", scope: .readAndEdit, lifetime: .days(1), book: Self.book, at: Self.now)
        let access = NativeAgentAccess(store: store, token: issued.token) { Self.now }
        let server = NativeAgentServer(version: "test", instructions: "", tools: []) {
            () throws(NativeAgentRefusal) in try access.level(serving: Self.book)
        }
        let line = Data(
            (#"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{"_meta":{"#
                + #""io.modelcontextprotocol/protocolVersion":"2026-07-28","#
                + #""io.modelcontextprotocol/clientCapabilities":{}}}}"#).utf8)
        let first = try JSONDecoder().decode(NativeAgentJSON.self, from: try #require(await server.handle(line)))
        #expect(first["result"] != nil)
        try store.revoke(issued.grant.id, at: Self.now)
        for _ in 0..<3 {
            let reply = try JSONDecoder().decode(
                NativeAgentJSON.self, from: try #require(await server.handle(line)))
            #expect(reply["error"]?["data"]?["reason"] == "token-revoked")
            #expect(reply["result"] == nil)
        }
        #expect(store.grants().first?.revokedAt == Self.now)
    }
}
