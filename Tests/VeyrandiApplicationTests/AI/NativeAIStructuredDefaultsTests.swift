import Foundation
import Testing
import VeyrandiApplication

struct NativeAIStructuredDefaultsTests {
    private struct MinimalService: NativeAIService {
        func generate(
            _ request: NativeAIStructuredRequest, provider: NativeAIProvider
        ) async throws -> NativeAIStructuredResponse {
            .init(json: Data(request.input.utf8), returnedModel: request.model)
        }
        func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws -> NativeAIAccountFacts {
            throw NativeAIFailure.missingKey
        }
        func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
            throw NativeAIFailure.missingKey
        }
        func storedHandles(_ provider: NativeAIProvider) async throws -> Set<UUID> { [] }
        func removeKey(_ provider: NativeAIProvider, handle: UUID) async throws {}
        func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws
            -> NativeAIModelCatalog
        {
            throw NativeAIFailure.incompleteCatalog
        }
        func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) async throws
            -> NativeAIAccountFacts
        {
            throw NativeAIFailure.missingKey
        }
    }

    private let request = NativeAIStructuredRequest(
        model: "synthetic-model", instructions: "Answer.", input: "payload", schemaName: "answer",
        schema: .object([.init("ok", .boolean)]))

    @Test func streamingFallsBackToTheSingleResponse() async throws {
        let response = try await MinimalService().generate(request, provider: .openAI) { _ in }
        #expect(response.json == Data("payload".utf8))
        #expect(response.returnedModel == "synthetic-model")
    }

    @Test func aServiceWithoutTokenCountingReportsNoCount() async throws {
        #expect(try await MinimalService().countInputTokens(request, provider: .anthropic) == nil)
    }

    @Test func schemaEncodesEveryShapeWithRequiredPropertiesAndNoExtras() throws {
        let schema = NativeJSONSchema.object([
            .init("kind", .string(oneOf: ["a", "b"])), .init("note", .string), .init("flag", .boolean),
            .init("items", .array(.string)),
        ])
        let data = try JSONEncoder().encode(schema)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(root["type"] as? String == "object")
        #expect(root["additionalProperties"] as? Bool == false)
        #expect(root["required"] as? [String] == ["kind", "note", "flag", "items"])
        let properties = try #require(root["properties"] as? [String: [String: Any]])
        #expect(properties["kind"]?["enum"] as? [String] == ["a", "b"])
        #expect(properties["note"]?["enum"] == nil)
        #expect(properties["flag"]?["type"] as? String == "boolean")
        #expect(properties["items"]?["type"] as? String == "array")
    }

    @Test func requestSizeCountsInstructionsSchemaAndInput() throws {
        let bare = NativeAIStructuredRequest(
            model: "synthetic-model", instructions: "", input: "", schemaName: "answer", schema: request.schema)
        let instructed = NativeAIStructuredRequest(
            model: "synthetic-model", instructions: "Answer.", input: "", schemaName: "answer",
            schema: request.schema)
        #expect(bare.estimateBytes > 0)
        #expect(instructed.estimateBytes == bare.estimateBytes + 7)
        #expect(request.estimateBytes == bare.estimateBytes + 14)
    }
}
