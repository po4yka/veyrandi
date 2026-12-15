import CryptoKit
import Foundation

public struct NativeAgentSkill: Sendable {
    public static let extensionKey = "io.modelcontextprotocol/skills"

    public let name: String
    public let summary: String
    public let body: String

    public init(name: String, summary: String, body: String) {
        self.name = name
        self.summary = summary
        self.body = body
    }

    public var uri: String { "skill://\(name)/SKILL.md" }

    public var text: String { "---\nname: \(name)\ndescription: \(summary)\n---\n\n\(body)\n" }

    var entry: NativeAgentJSON {
        let bytes = Data(text.utf8)
        let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        return [
            "uri": .string(uri), "frontmatter": ["name": .string(name), "description": .string(summary)],
            "resources": [["uri": .string(uri), "digest": .string("sha256:" + digest), "size": .integer(bytes.count)]],
        ]
    }

    var resource: NativeAgentJSON {
        ["uri": .string(uri), "name": .string(name), "description": .string(summary), "mimeType": "text/markdown"]
    }

    var contents: NativeAgentJSON { ["uri": .string(uri), "mimeType": "text/markdown", "text": .string(text)] }
}
