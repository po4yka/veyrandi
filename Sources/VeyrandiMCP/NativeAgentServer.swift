public import Foundation
import MCP
public import VeyrandiApplication
public import VeyrandiPersistence

public actor NativeAgentServer {
    public static let cacheMilliseconds = 300_000
    private static let revisions = [Version.v2026_07_28, Version.v2025_11_25, Version.v2025_06_18]

    private let server: Server
    private let skills: [NativeAgentSkill]
    private let tools: [NativeAgentTool]
    private let authorize: @Sendable () async throws(NativeAgentRefusal) -> NativeAgentLevel
    private var client: InMemoryTransport?
    private var initialized = false
    private var handling = false
    private var level: NativeAgentLevel?

    public init(
        version: String, instructions: String, skills: [NativeAgentSkill] = [], tools: [NativeAgentTool],
        authorize: @escaping @Sendable () async throws(NativeAgentRefusal) -> NativeAgentLevel
    ) {
        server = Server(
            name: "veyrandi", version: version, instructions: instructions,
            configuration: .init(
                isStrict: true, protocolVersions: Self.revisions,
                defaultCacheHint: .init(timeToLive: .milliseconds(Self.cacheMilliseconds), scope: .private),
                maximumSubscriptionStreams: 0))
        self.skills = skills
        self.tools = tools
        self.authorize = authorize
    }

    deinit {
        let server = server
        Task { await server.stop() }
    }

    public func serve() async throws {
        var line = Data()
        for try await byte in FileHandle.standardInput.bytes {
            guard byte == UInt8(ascii: "\n") else {
                line.append(byte)
                continue
            }
            if line.last == UInt8(ascii: "\r") { line.removeLast() }
            try await respond(to: line)
            line = Data()
        }
        try await respond(to: line)
    }

    private func respond(to line: Data) async throws {
        guard !line.isEmpty, let reply = await handle(line) else { return }
        try FileHandle.standardOutput.write(contentsOf: reply + Data("\n".utf8))
    }

    public func handle(_ line: Data) async -> Data? {
        let message: Value
        do {
            message = try JSONDecoder().decode(Value.self, from: line)
        } catch {
            return Self.failure(nil, .parseError(nil))
        }
        guard var fields = message.objectValue else { return Self.failure(nil, .invalidRequest(nil)) }
        if fields["result"] != nil || fields["error"] != nil { return nil }
        guard let method = fields["method"]?.stringValue, fields["jsonrpc"] == "2.0" else {
            return Self.failure(nil, .invalidRequest(nil))
        }
        let id: ID
        switch fields["id"] {
        case .none, .null: return nil
        case .string(let value): id = .string(value)
        case .int(let value): id = .number(value)
        default: return Self.failure(nil, .invalidRequest(nil))
        }
        if method == Initialize.name && fields["params"] == nil { fields["params"] = [:] }
        return await dispatch(id: id, method: method, fields: fields)
    }

    private func dispatch(id: ID, method: String, fields: [String: Value]) async -> Data {
        guard !handling else { return Self.failure(id, .invalidRequest("A request is in progress")) }
        handling = true
        defer {
            level = nil
            handling = false
        }
        do {
            level = try await authorize()
        } catch {
            let refusal = MCPError.serverError(
                code: .invalidRequest, message: error.message, data: ["reason": .string(error.reason)])
            return Self.failure(id, refusal)
        }
        do {
            try check(method, params: fields["params"])
            if method == Initialize.name && initialized {
                await server.stop()
                client = nil
                initialized = false
            }
            let transport = try await connection()
            try await transport.send(JSONEncoder().encode(fields))
            for try await reply in await transport.receive() {
                return try response(reply, method: method)
            }
        } catch let error as MCPError {
            return Self.failure(id, error)
        } catch {
            return Self.failure(id, .internalError(nil))
        }
        return Self.failure(id, .internalError(nil))
    }

    private func response(_ reply: Data, method: String) throws -> Data {
        guard method == Initialize.name || method == CallTool.name else { return reply }
        guard var message = try JSONDecoder().decode(Value.self, from: reply).objectValue,
            var result = message["result"]?.objectValue
        else { return reply }
        if method == Initialize.name {
            initialized = true
            result["capabilities"] = skills.isEmpty ? ["tools": [:]] : ["tools": [:], "resources": [:]]
        } else if result["isError"] == nil {
            result["isError"] = false
        }
        message["result"] = .object(result)
        return try JSONEncoder().encode(message)
    }

    private func check(_ method: String, params: Value?) throws {
        let meta = params?.objectValue?["_meta"]?.objectValue
        let version = meta?[MetaKey.protocolVersion]
        if method != Initialize.name && version == nil && !initialized {
            throw MCPError.invalidParams("Missing protocol version")
        }
        if let version, version != .string(Version.v2026_07_28) {
            throw MCPError.unsupportedProtocolVersion(supported: Self.revisions, requested: version.stringValue)
        }
        if method == CallTool.name, params?.objectValue?["arguments"] == .null {
            throw MCPError.invalidParams("Expected an object for arguments")
        }
        switch method {
        case Initialize.name, Ping.name, DiscoverServer.name, ListTools.name, CallTool.name:
            return
        case ListResources.name, ListResourceTemplates.name, ReadResource.name:
            if !skills.isEmpty { return }
        case ListSkills.name, GetSkill.name:
            let capabilities = meta?[MetaKey.clientCapabilities]?.objectValue
            if version != nil, !skills.isEmpty,
                capabilities?["extensions"]?.objectValue?[NativeAgentSkill.extensionKey]?.objectValue != nil
            {
                return
            }
        default: break
        }
        throw MCPError.methodNotFound(nil)
    }

    private func connection() async throws -> InMemoryTransport {
        if let client { return client }
        let definitions = try tools.map(Tool.init)
        await server.setHandler(for: ListTools.self) { [weak self] _, _ in
            guard let self, let level = await self.level else { throw MCPError.invalidRequest(nil) }
            return .init(tools: zip(self.tools, definitions).compactMap { $0.level <= level ? $1 : nil })
        }
        await server.setHandler(for: CallTool.self) { [weak self] params, _ in
            guard let self, let level = await self.level else { throw MCPError.invalidRequest(nil) }
            guard let tool = self.tools.first(where: { $0.name == params.name }) else {
                throw MCPError.invalidParams("Unknown tool")
            }
            return try await Self.call(tool, arguments: params.arguments ?? [:], level: level)
        }
        if !skills.isEmpty {
            try await server.serveSkills(from: NativeAgentCatalog(skills))
            await server.setHandler(for: ListResourceTemplates.self) { _, _ in .init(templates: []) }
        }
        let pair = InMemoryTransport.makePair()
        try await server.start(transport: pair.server)
        try await pair.client.connect()
        client = pair.client
        return pair.client
    }

    private static func call(_ tool: NativeAgentTool, arguments: [String: Value], level: NativeAgentLevel) async throws
        -> CallTool.Result
    {
        let input = try JSONDecoder().decode(NativeAgentJSON.self, from: JSONEncoder().encode(arguments))
        do {
            let value = try await tool.execute(input, level: level)
            let bytes = try value.encoded()
            guard let text = String(bytes: bytes, encoding: .utf8) else { throw MCPError.internalError(nil) }
            return .init(
                content: [.text(text)],
                structuredContent: try JSONDecoder().decode(Value.self, from: bytes), isError: false)
        } catch let error as NativeAgentToolError {
            guard let text = String(bytes: try error.json.encoded(), encoding: .utf8) else {
                throw MCPError.internalError(nil)
            }
            return .error(text)
        }
    }

    private static func failure(_ id: ID?, _ error: MCPError) -> Data {
        do {
            return try JSONEncoder().encode(Response<Ping>(id: id, error: error))
        } catch {
            return Data(#"{"error":{"code":-32603,"message":"Internal error"},"id":null,"jsonrpc":"2.0"}"#.utf8)
        }
    }
}
