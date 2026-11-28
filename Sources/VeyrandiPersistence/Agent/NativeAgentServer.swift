public import Foundation

public actor NativeAgentServer {
    public static let modernRevision = "2026-07-28"
    public static let legacyRevisions = ["2025-11-25", "2025-06-18"]
    public static let cacheMilliseconds = 300_000

    private static let revisionKey = "io.modelcontextprotocol/protocolVersion"
    private static let capabilitiesKey = "io.modelcontextprotocol/clientCapabilities"
    private static let serverKey = "io.modelcontextprotocol/serverInfo"

    private let version: String
    private let instructions: String
    private let tools: [NativeAgentTool]
    private let authorize: @Sendable () async throws(NativeAgentRefusal) -> NativeAgentLevel
    private var handshake = false

    public init(
        version: String, instructions: String, tools: [NativeAgentTool],
        authorize: @escaping @Sendable () async throws(NativeAgentRefusal) -> NativeAgentLevel
    ) {
        self.version = version
        self.instructions = instructions
        self.tools = tools
        self.authorize = authorize
    }

    public func handle(_ line: Data) async -> Data? {
        let message: NativeAgentJSON
        do {
            message = try JSONDecoder().decode(NativeAgentJSON.self, from: line)
        } catch {
            return Self.encoded(Self.failure(.null, -32700, "Parse error"))
        }
        guard case .object(let fields) = message else {
            return Self.encoded(Self.failure(.null, -32600, "Invalid request"))
        }
        guard let method = fields["method"]?.text else {
            if fields["result"] != nil || fields["error"] != nil { return nil }
            return Self.encoded(Self.failure(fields["id"] ?? .null, -32600, "Invalid request"))
        }
        guard let id = fields["id"], id != .null else { return nil }
        return Self.encoded(await respond(id: id, method: method, params: fields["params"] ?? [:]))
    }

    private func respond(id: NativeAgentJSON, method: String, params: NativeAgentJSON) async -> NativeAgentJSON {
        let level: NativeAgentLevel
        do {
            level = try await authorize()
        } catch {
            return Self.failure(id, -32600, "Not authorized", data: ["reason": .string(error.reason)])
        }
        if method == "initialize" {
            handshake = true
            return Self.success(
                id,
                [
                    "protocolVersion": .string(Self.handshakeRevision(params)), "capabilities": ["tools": [:]],
                    "serverInfo": serverInfo, "instructions": .string(instructions),
                ])
        }
        switch era(of: params) {
        case .rejected(let code, let message, let data): return Self.failure(id, code, message, data: data)
        case .modern: return await dispatch(id: id, method: method, params: params, level: level, modern: true)
        case .legacy: return await dispatch(id: id, method: method, params: params, level: level, modern: false)
        }
    }

    private enum Era {
        case modern, legacy
        case rejected(Int, String, NativeAgentJSON?)
    }

    private func era(of params: NativeAgentJSON) -> Era {
        let meta = params["_meta"]
        guard let requested = meta?[Self.revisionKey] else {
            return handshake ? .legacy : .rejected(-32602, "Missing protocol version", nil)
        }
        guard requested == .string(Self.modernRevision) else {
            return .rejected(
                -32022, "Unsupported protocol version", ["supported": Self.revisions, "requested": requested])
        }
        guard meta?[Self.capabilitiesKey] != nil else { return .rejected(-32602, "Missing client capabilities", nil) }
        return .modern
    }

    private func dispatch(
        id: NativeAgentJSON, method: String, params: NativeAgentJSON, level: NativeAgentLevel, modern: Bool
    ) async -> NativeAgentJSON {
        switch method {
        case "server/discover" where modern:
            return Self.success(
                id,
                Self.complete(
                    [
                        "supportedVersions": Self.revisions, "capabilities": ["tools": [:]],
                        "instructions": .string(instructions), "_meta": [Self.serverKey: serverInfo],
                    ], modern: true, cached: true))
        case "ping" where !modern:
            return Self.success(id, [:])
        case "tools/list":
            let listed = tools.filter { $0.level <= level }.map(\.definition)
            return Self.success(id, Self.complete(["tools": .array(listed)], modern: modern, cached: true))
        case "tools/call":
            guard let name = params["name"]?.text, let tool = tools.first(where: { $0.name == name }) else {
                return Self.failure(id, -32602, "Unknown tool")
            }
            let result = await call(tool, arguments: params["arguments"] ?? [:], level: level)
            return Self.success(id, Self.complete(result, modern: modern, cached: false))
        default:
            return Self.failure(id, -32601, "Method not found")
        }
    }

    private func call(_ tool: NativeAgentTool, arguments: NativeAgentJSON, level: NativeAgentLevel) async
        -> [String: NativeAgentJSON]
    {
        do throws(NativeAgentToolError) {
            guard tool.level <= level else {
                throw NativeAgentToolError(.forbidden, "The grant does not permit this tool.")
            }
            try arguments.requireInputShape(tool.input)
            let value = try await tool.call(arguments, level)
            return ["content": [Self.text(value)], "structuredContent": value, "isError": false]
        } catch {
            return ["content": [Self.text(error.json)], "isError": true]
        }
    }

    private var serverInfo: NativeAgentJSON { ["name": "veyrandi", "version": .string(version)] }

    private static let revisions = NativeAgentJSON.array(([modernRevision] + legacyRevisions).map { .string($0) })

    private static func handshakeRevision(_ params: NativeAgentJSON) -> String {
        guard let requested = params["protocolVersion"]?.text, legacyRevisions.contains(requested) else {
            return legacyRevisions[0]
        }
        return requested
    }

    private static func text(_ value: NativeAgentJSON) -> NativeAgentJSON {
        let failure: NativeAgentJSON = ["type": "text", "text": "The result could not be encoded."]
        do {
            let data = try value.encoded()
            guard let json = String(bytes: data, encoding: .utf8) else { return failure }
            return ["type": "text", "text": .string(json)]
        } catch {
            return failure
        }
    }

    private static func complete(_ fields: [String: NativeAgentJSON], modern: Bool, cached: Bool)
        -> NativeAgentJSON
    {
        guard modern else { return .object(fields) }
        var result = fields
        result["resultType"] = "complete"
        if cached {
            result["ttlMs"] = .integer(cacheMilliseconds)
            result["cacheScope"] = "private"
        }
        return .object(result)
    }

    private static func success(_ id: NativeAgentJSON, _ result: NativeAgentJSON) -> NativeAgentJSON {
        ["jsonrpc": "2.0", "id": id, "result": result]
    }

    private static func failure(
        _ id: NativeAgentJSON, _ code: Int, _ message: String, data: NativeAgentJSON? = nil
    ) -> NativeAgentJSON {
        var error: [String: NativeAgentJSON] = ["code": .integer(code), "message": .string(message)]
        if let data { error["data"] = data }
        return ["jsonrpc": "2.0", "id": id, "error": .object(error)]
    }

    private static func encoded(_ message: NativeAgentJSON) -> Data {
        do {
            return try message.encoded()
        } catch {
            return Data(#"{"error":{"code":-32603,"message":"Internal error"},"id":null,"jsonrpc":"2.0"}"#.utf8)
        }
    }
}
