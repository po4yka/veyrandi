import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

private let request = NativeAIStructuredRequest(
    model: "gpt-6.1-terra", instructions: "Select facts.", input: #"{"facts":[]}"#, schemaName: "selection",
    schema: .object([.init("ok", .boolean)]), maxOutputTokens: 512)

private func body(_ request: SecureHTTPRequest?) throws -> [String: Any] {
    let data = try #require(request?.body)
    return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
}

private func counting(
    _ responses: [SecureHTTPResponse]
) -> (NativeAIClient, FXScriptedTransport) {
    let queue = ResponseQueue(responses)
    let transport = FXScriptedTransport { _ in queue.next() }
    let keys = NativeAIMemoryKeys([.openAI: "sk-test-1234", .anthropic: "sk-ant-5678", .openRouter: "sk-or-9012"])
    return (NativeAIClient(transport: transport, keys: keys, now: Date.init) { _ in }, transport)
}

private func count(_ value: Int) -> SecureHTTPResponse {
    SecureHTTPResponse(status: 200, data: Data(#"{"input_tokens":\#(value)}"#.utf8))
}

struct NativeAITokenCountTests {
    @Test func openAICountSendsTheSameInputAndSchemaWithoutStorageOrOutputFields() throws {
        let http = try OpenAIResponsesAdapter().countRequest(request, key: "sk-test-1234")
        #expect(http?.url.absoluteString == "https://api.openai.com/v1/responses/input_tokens")
        #expect(http?.method == .post)
        #expect(http?.headers["Authorization"] == "Bearer sk-test-1234")
        let sent = try body(http)
        #expect(sent["input"] as? String == request.input)
        #expect(sent["instructions"] as? String == request.instructions)
        #expect((sent["text"] as? [String: Any])?["format"] != nil)
        #expect(sent["store"] == nil)
        #expect(sent["max_output_tokens"] == nil)
    }

    @Test func anthropicCountSendsTheSameMessageAndSchemaWithoutAnOutputLimit() throws {
        let http = try AnthropicMessagesAdapter().countRequest(request, key: "sk-ant-5678")
        #expect(http?.url.absoluteString == "https://api.anthropic.com/v1/messages/count_tokens")
        #expect(http?.headers["x-api-key"] == "sk-ant-5678")
        #expect(http?.headers["anthropic-version"] == "2023-06-01")
        let sent = try body(http)
        #expect(sent["system"] as? String == request.instructions)
        #expect(sent["output_config"] != nil)
        #expect(sent["max_tokens"] == nil)
    }

    @Test func clientReadsTheCountAndOpenRouterSendsNothing() async throws {
        let (client, transport) = counting([count(321)])
        #expect(try await client.countInputTokens(request, provider: .anthropic) == 321)
        #expect(try await client.countInputTokens(request, provider: .openRouter) == nil)
        #expect(await transport.recorded().count == 1)
    }

    @Test func countFailuresAreClassifiedLikeGeneration() async {
        let rejected = SecureHTTPResponse(
            status: 401, data: Data(#"{"error":{"type":"authentication_error"}}"#.utf8))
        let (client, _) = counting([rejected])
        await #expect(throws: NativeAIFailure.keyRejected) {
            try await client.countInputTokens(request, provider: .anthropic)
        }
        let (broken, _) = counting([SecureHTTPResponse(status: 200, data: Data("{}".utf8))])
        await #expect(throws: NativeAIFailure.invalidOutput) {
            try await broken.countInputTokens(request, provider: .openAI)
        }
    }
}

struct NativeAICaptureCountTests {
    @Test func textWithoutAmountsIsNotSentForACount() async throws {
        let (client, transport) = counting([count(321)])
        let extractor = CloudCaptureExtractor(
            service: client, provider: .openAI, model: "gpt-6.1-terra", credentialHandle: UUID())
        let input = try NativeCaptureInput(
            source: .text, text: "Nothing to record here", today: FinancialDate(year: 2026, month: 11, day: 3),
            localeIdentifier: "en_US")
        #expect(try await extractor.countInputTokens(input) == 0)
        #expect(await transport.recorded().isEmpty)
    }
}
