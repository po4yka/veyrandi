import Foundation
import MCP
import VeyrandiPersistence

struct NativeAgentCatalog: SkillCatalog {
    private let catalog: InMemorySkillCatalog

    init(_ skills: [NativeAgentSkill]) throws {
        catalog = try InMemorySkillCatalog(
            skills.map {
                try SkillPackage(path: $0.name, files: ["SKILL.md": Data($0.text.utf8)])
            })
    }

    func listSkills(cursor: String?, context: Server.HandlerContext) async throws -> ListSkills.Result {
        try await catalog.listSkills(cursor: cursor, context: context)
    }

    func skill(uri: String, context: Server.HandlerContext) async -> Skill? {
        await catalog.skill(uri: uri, context: context)
    }

    func readResource(uri: String, context: Server.HandlerContext) async throws -> ReadResource.Result? {
        guard let resource = await catalog.readResource(uri: uri, context: context) else {
            throw MCPError.serverError(
                code: context.isStateless ? .invalidParams : -32002, message: "Unknown resource")
        }
        return resource
    }
}

extension Tool {
    init(_ tool: NativeAgentTool) throws {
        let read = tool.effect == .read
        let hints = Annotations(
            readOnlyHint: read, destructiveHint: read ? nil : tool.effect == .destructive,
            idempotentHint: read ? nil : true, openWorldHint: false)
        self.init(
            name: tool.name, description: tool.summary, inputSchema: try Value(encoding: tool.input),
            title: tool.title, annotations: hints, outputSchema: try Value(encoding: tool.output))
    }
}
