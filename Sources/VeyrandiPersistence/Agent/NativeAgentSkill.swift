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
}
