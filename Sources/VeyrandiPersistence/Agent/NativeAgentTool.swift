public enum NativeAgentLevel: Int, Hashable, Sendable, Comparable {
    case read, propose, edit

    public static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
}

public enum NativeAgentEffect: Hashable, Sendable {
    case read, additive, destructive

    var annotations: NativeAgentJSON {
        switch self {
        case .read: ["readOnlyHint": true, "openWorldHint": false]
        case .additive:
            ["readOnlyHint": false, "destructiveHint": false, "idempotentHint": true, "openWorldHint": false]
        case .destructive:
            ["readOnlyHint": false, "destructiveHint": true, "idempotentHint": true, "openWorldHint": false]
        }
    }
}

public struct NativeAgentRefusal: Error, Hashable, Sendable {
    public let reason: String
    public init(reason: String) { self.reason = reason }
}

public struct NativeAgentToolError: Error, Hashable, Sendable {
    public enum Code: String, Hashable, Sendable {
        case forbidden, invalid, unsupported, conflict, duplicate, rate, unavailable
    }

    public static let messageLimit = 2_000

    public let code: Code
    public let message: String
    public let items: [NativeAgentJSON]

    public init(_ code: Code, _ message: String, items: [NativeAgentJSON] = []) {
        self.code = code
        self.message = String(message.prefix(Self.messageLimit))
        self.items = items
    }

    var json: NativeAgentJSON {
        ["code": .string(code.rawValue), "message": .string(message), "items": .array(items)]
    }
}

public struct NativeAgentTool: Sendable {
    public typealias Call =
        @Sendable (NativeAgentJSON, NativeAgentLevel) async throws(NativeAgentToolError) -> NativeAgentJSON

    public let name: String
    public let title: String
    public let summary: String
    public let level: NativeAgentLevel
    public let effect: NativeAgentEffect
    public let input: NativeAgentJSON
    public let output: NativeAgentJSON
    let call: Call

    public init(
        name: String, title: String, summary: String, level: NativeAgentLevel, effect: NativeAgentEffect,
        input: NativeAgentJSON, output: NativeAgentJSON, call: @escaping Call
    ) {
        self.name = name; self.title = title; self.summary = summary; self.level = level; self.effect = effect
        self.input = input; self.output = output; self.call = call
    }

    var definition: NativeAgentJSON {
        [
            "name": .string(name), "title": .string(title), "description": .string(summary), "inputSchema": input,
            "outputSchema": output, "annotations": effect.annotations,
        ]
    }
}
