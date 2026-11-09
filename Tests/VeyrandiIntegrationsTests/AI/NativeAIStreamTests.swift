import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

private let schema = NativeJSONSchema.object([.init("a", .array(.string))])
private let request = NativeAIStructuredRequest(
    model: "model-1", instructions: "Answer.", input: #"{"facts":[]}"#, schemaName: "answer", schema: schema,
    maxOutputTokens: 512)
private let keys: [NativeAIProvider: String] = [
    .openAI: "sk-test-1234", .anthropic: "sk-ant-5678", .openRouter: "sk-or-9012",
]

/// A server-sent event body: one `data:` line for each event, then the end marker that some providers send.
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
    let client = NativeAIClient(transport: transport, keys: NativeAIMemoryKeys(keys)) { _ in }
    let log = TextLog()
    let answer = try await client.generate(request, provider: provider) { await log.add($0) }
    let sent = try #require(await transport.recorded().first?.body)
    let body = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Any])
    return (answer, await log.items, body)
}

/// Streaming changes only how the answer arrives: the final answer, its usage and its checks are the same as
/// for a whole response.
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
                // The provider writes the cost as a short decimal number.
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
