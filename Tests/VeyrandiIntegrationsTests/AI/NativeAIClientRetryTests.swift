import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

private let request = NativeAIStructuredRequest(
    model: "claude-haiku-5-5", instructions: "Select facts.", input: #"{"facts":[]}"#, schemaName: "selection",
    schema: .object([.init("ok", .boolean)]), maxOutputTokens: 512)

private func answer(_ value: Any, status: Int) -> SecureHTTPResponse {
    SecureHTTPResponse(
        status: status, data: (try? JSONSerialization.data(withJSONObject: value)) ?? Data(), headers: [:])
}

private func client(_ responses: [SecureHTTPResponse]) -> (NativeAIClient, FXScriptedTransport) {
    let queue = ResponseQueue(responses)
    let transport = FXScriptedTransport { _ in queue.next() }
    return (
        NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.anthropic: "sk-ant-5678"]), now: Date.init
        ) { _ in
        }, transport
    )
}

struct NativeAIClientRetryTests {
    enum Call: CaseIterable { case generate, stream, countTokens, catalog }

    @Test(arguments: Call.allCases, [false, true])
    func changedKeyDuringRetryWaitPreventsAnotherSend(call: Call, replace: Bool) async {
        let initial = "synthetic-value"
        let keys = NativeAIMemoryKeys([.anthropic: initial])
        let overloaded = answer(["error": ["type": "overloaded_error"]], status: 529)
        let transport = FXScriptedTransport { _ in overloaded }
        let client = NativeAIClient(transport: transport, keys: keys, now: Date.init) { _ in
            if replace {
                await keys.save(initial, for: .anthropic, handle: UUID())
            } else {
                await keys.remove(for: .anthropic, handle: testAIKeyHandle)
            }
        }
        await #expect(throws: NativeAIFailure.missingKey) {
            switch call {
            case .generate: _ = try await client.generate(request, provider: .anthropic)
            case .stream: _ = try await client.generate(request, provider: .anthropic) { _ in }
            case .countTokens: _ = try await client.countInputTokens(request, provider: .anthropic)
            case .catalog: _ = try await client.catalog(.anthropic, handle: testAIKeyHandle, at: Date())
            }
        }
        #expect(await transport.recorded().count == 1)
    }

    @Test func aStreamThatIsRateLimitedTwiceReportsTheRateLimit() async {
        let limited = answer(["error": ["type": "rate_limit_error"]], status: 429)
        let (client, transport) = client([limited, limited])
        await #expect(throws: NativeAIFailure.rateLimited) {
            try await client.generate(request, provider: .anthropic) { _ in }
        }
        #expect(await transport.recorded().count == 2)
    }

    @Test func aTokenCountThatIsOverloadedTwiceReportsTheOverload() async {
        let overloaded = answer(["error": ["type": "overloaded_error"]], status: 529)
        let (client, _) = client([overloaded, overloaded])
        await #expect(throws: NativeAIFailure.overloaded) {
            try await client.countInputTokens(request, provider: .anthropic)
        }
    }

    @Test func aServerErrorIsNotSentAgain() async {
        let (client, transport) = client([
            answer(["error": ["type": "api_error"]], status: 500),
            answer(["stop_reason": "end_turn", "content": [["type": "text", "text": "{}"]]], status: 200),
        ])
        await #expect(throws: NativeAIFailure.serverError) { try await client.generate(request, provider: .anthropic) }
        #expect(await transport.recorded().count == 1)
    }
}
