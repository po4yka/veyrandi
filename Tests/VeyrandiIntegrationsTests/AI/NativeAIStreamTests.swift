import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

private let schema = NativeJSONSchema.object([.init("a", .array(.string))])
private let keys: [NativeAIProvider: String] = [
    .openAI: "sk-test-1234", .anthropic: "sk-ant-5678", .openRouter: "sk-or-9012",
]

private func events(_ items: [[String: Any]], raw: [String] = [], done: Bool = false) -> SecureHTTPResponse {
    var text = ": keep-alive\n\n"
    for item in items {
        let data = (try? JSONSerialization.data(withJSONObject: item)) ?? Data()
        text += "data: " + (String(data: data, encoding: .utf8) ?? "") + "\r\n\r\n"
    }
    for line in raw { text += "data: " + line + "\n\n" }
    if done { text += "data: [DONE]\n\n" }
    return SecureHTTPResponse(
        status: 200, data: Data(text.utf8), headers: ["content-type": "text/event-stream", "request-id": "req-1"])
}

private actor TextLog {
    private(set) var items: [String] = []
    func add(_ text: String) { items.append(text) }
}

private func stream(
    _ response: SecureHTTPResponse, provider: NativeAIProvider
) async throws -> (NativeAIStructuredResponse, [String], [String: Any]) {
    let transport = FXScriptedTransport { _ in response }
    let client = NativeAIClient(transport: transport, keys: NativeAIMemoryKeys(keys), now: Date.init) { _ in }
    let log = TextLog()
    let request = NativeAIStructuredRequest(
        model: provider == .openAI ? "gpt-6.1-terra" : "model-1", instructions: "Answer.", input: #"{"facts":[]}"#,
        schemaName: "answer", schema: schema, maxOutputTokens: 512)
    let answer = try await client.generate(request, provider: provider) { await log.add($0) }
    let sent = try #require(await transport.recorded().first?.body)
    let body = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Any])
    return (answer, await log.items, body)
}

struct NativeAIStreamTests {
    @Test func openAIStreamsTheTextAndReadsTheCompletedResponse() async throws {
        let completed: [String: Any] = [
            "status": "completed", "model": "model-1",
            "output": [["type": "message", "content": [["type": "output_text", "text": #"{"a":["x"]}"#]]]],
            "usage": ["input_tokens": 12, "output_tokens": 4],
        ]
        let (answer, steps, body) = try await stream(
            events([
                ["type": "response.created", "response": ["status": "in_progress"]],
                ["type": "response.output_text.delta", "delta": #"{"a":"#],
                ["type": "response.output_text.delta", "delta": #"["x"]}"#],
                ["type": "response.completed", "response": completed],
            ]), provider: .openAI)
        #expect(body["stream"] as? Bool == true)
        #expect(steps == [#"{"a":"#, #"{"a":["x"]}"#])
        #expect(answer.json == Data(#"{"a":["x"]}"#.utf8))
        #expect(answer.usage?.inputTokens == 12 && answer.usage?.outputTokens == 4)
    }

    @Test func anOpenAIStreamThatEndsIncompleteNeverCompletes() async {
        let incomplete: [String: Any] = ["status": "incomplete", "incomplete_details": ["reason": "max_output_tokens"]]
        await #expect(throws: NativeAIFailure.truncated) {
            try await stream(
                events([
                    ["type": "response.output_text.delta", "delta": #"{"a":"#],
                    ["type": "response.incomplete", "response": incomplete],
                ]), provider: .openAI)
        }
    }

    @Test func anthropicStreamsTextDeltasAndAddsTheUsageOfBothEvents() async throws {
        let (answer, steps, body) = try await stream(
            events([
                ["type": "message_start", "message": ["model": "model-1", "usage": ["input_tokens": 12]]],
                ["type": "content_block_start", "index": 0, "content_block": ["type": "text", "text": ""]],
                ["type": "content_block_delta", "index": 0, "delta": ["type": "text_delta", "text": #"{"a":"#]],
                ["type": "content_block_delta", "index": 0, "delta": ["type": "text_delta", "text": #"[]}"#]],
                ["type": "message_delta", "delta": ["stop_reason": "end_turn"], "usage": ["output_tokens": 4]],
                ["type": "message_stop"],
            ]), provider: .anthropic)
        #expect(body["stream"] as? Bool == true)
        #expect(steps == [#"{"a":"#, #"{"a":[]}"#])
        #expect(answer.json == Data(#"{"a":[]}"#.utf8))
        #expect(answer.usage?.inputTokens == 12 && answer.usage?.outputTokens == 4)
        #expect(answer.requestID == "req-1")
    }

    @Test func anAnthropicStreamCutAtTheTokenLimitIsTruncated() async {
        await #expect(throws: NativeAIFailure.truncated) {
            try await stream(
                events([
                    ["type": "content_block_delta", "delta": ["type": "text_delta", "text": #"{"a":"#]],
                    ["type": "message_delta", "delta": ["stop_reason": "max_tokens"], "usage": ["output_tokens": 512]],
                ]), provider: .anthropic)
        }
    }

    @Test func openRouterStreamsChunksAndKeepsTheReportedCostOfTheLastChunk() async throws {
        let (answer, steps, body) = try await stream(
            events(
                [
                    ["id": "gen-1", "model": "model-1", "choices": [["delta": ["content": #"{"a":"#]]]],
                    ["id": "gen-1", "model": "model-1", "choices": [["delta": ["content": #"[]}"#]]]],
                ],
                raw: [
                    #"{"id":"gen-1","model":"model-1","provider":"Upstream","choices":[{"delta":{"content":""},"#
                        + #""finish_reason":"stop"}],"usage":{"prompt_tokens":12,"completion_tokens":4,"cost":0.0004}}"#
                ], done: true), provider: .openRouter)
        #expect(body["stream"] as? Bool == true)
        #expect(steps == [#"{"a":"#, #"{"a":[]}"#])
        #expect(answer.json == Data(#"{"a":[]}"#.utf8))
        #expect(answer.upstream == "Upstream" && answer.usage?.reportedCostUSD == "0.0004")
        #expect(answer.requestID == "gen-1")
    }

    @Test func openRouterNullFieldsDoNotShadowTheResultOrUsage() throws {
        let adapter = OpenRouterChatAdapter()
        let events: [[String: Any]] = [
            ["choices": [["finish_reason": "stop"]], "usage": ["prompt_tokens": 3, "completion_tokens": 2]],
            ["usage": NSNull(), "error": NSNull()],
        ]
        let body = try adapter.streamResponse(events, text: "{}")
        #expect(body["error"] == nil)
        #expect(body["usage"] as? [String: Int] == ["prompt_tokens": 3, "completion_tokens": 2])
    }

    @Test func anOpenRouterErrorInsideTheStreamIsAFailure() async {
        await #expect(throws: NativeAIFailure.self) {
            try await stream(
                events([
                    ["id": "gen-1", "model": "model-1", "choices": [["delta": ["content": #"{"a":"#]]]],
                    ["error": ["code": 502, "message": "Upstream failed"], "choices": [["finish_reason": "error"]]],
                ]), provider: .openRouter)
        }
    }

    @Test func aFailureStatusIsReadAsJSONAndNothingStreams() async {
        let rejected = SecureHTTPResponse(
            status: 401, data: Data(#"{"error":{"type":"invalid_request_error","code":"invalid_api_key"}}"#.utf8),
            headers: [:])
        await #expect(throws: NativeAIFailure.keyRejected) { try await stream(rejected, provider: .openAI) }
    }
}

private struct AuthorizedPlanSession: ChatGPTPlanStorage {
    let handle = UUID()

    func read(_ name: String) throws -> Data? {
        guard name == "session" else { return nil }
        return try JSONEncoder().encode(
            ChatGPTPlanRecord(
                handle: handle, client: "example-client", subject: "example-user", label: "Test account",
                access: "example-access", refresh: "", idToken: "example-id",
                scopes: ["chatgpt.tokens.use.direct"], expiry: .distantFuture))
    }

    func save(_ data: Data, as name: String) throws {
        Issue.record("Reading the catalog or generating with a current session must not replace it.")
        throw NativeAIFailure.keyStoreUnavailable
    }

    func client(_ transport: FXScriptedTransport) -> NativeAIClient {
        NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.openAI: "example-api-key"]),
            plan: ChatGPTPlanSession(transport: transport, vault: self), now: Date.init
        ) { _ in }
    }
}

struct ChatGPTPlanResponseTests {
    @Test(arguments: [
        ("subscription_sharing_usage_limit_exceeded", NativeAnalysisFailure.planLimitReached),
        ("subscription_sharing_user_not_eligible", .planUsageUnavailable),
        ("subscription_sharing_usage_unavailable", .rateLimited),
        ("subscription_sharing_user_unavailable", .rateLimited),
        ("subscription_sharing_unsupported_capability", .providerFailed),
    ])
    func streamErrorAfterValidJSONUsesPlanRecoveryWithoutRetry(code: String, failure: NativeAnalysisFailure)
        async throws
    {
        let session = AuthorizedPlanSession()
        let reply = events([
            ["type": "response.output_text.delta", "delta": #"{"sentences":[],"changes":[]}"#],
            ["type": "error", "code": code],
        ])
        let transport = FXScriptedTransport { _ in reply }
        let model = CloudAnalysisModel(service: session.client(transport))
        let input = NativeConversationInput(
            question: "What changed?", language: .english, context: .init(thread: [], records: [], categories: []),
            values: [], window: try .init(cutoff: fxDay(2026, 11, 20)), modelID: "plan-model",
            provider: .chatGPTPlan, credentialHandle: session.handle)

        await #expect(throws: failure) { try await model.converse(input, provider: .chatGPTPlan) }
        let requests = await transport.recorded()
        #expect(requests.map(\.url.path) == ["/v1/responses"])
        #expect(requests.first?.headers["Authorization"] == "Bearer example-access")
    }

    @Test func catalogDistinguishesAnEmptyPlanFromAnAPIKeyModelList() async throws {
        let session = AuthorizedPlanSession()
        let adapter = OpenAIResponsesAdapter(provider: .chatGPTPlan)
        let apiKeyCatalog = SecureHTTPResponse(status: 200, data: Data(#"{"object":"list","data":[]}"#.utf8))
        #expect(throws: NativeAIFailure.invalidOutput) { try adapter.parseCatalog(apiKeyCatalog) }

        let transport = FXScriptedTransport { _ in .init(status: 200, data: Data(#"{"models":[]}"#.utf8)) }
        let catalog = try await session.client(transport).catalog(.chatGPTPlan, handle: session.handle, at: Date())
        #expect(catalog.models.isEmpty)
        #expect(catalog.credentialHandle == session.handle)
        #expect(await transport.recorded().map(\.url.path) == ["/v1/models"])
    }
}
