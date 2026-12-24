import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

let testAIKeyHandle = UUID()

actor NativeAIMemoryKeys: NativeAIKeyStore {
    private var keys: [NativeAIProvider: String]
    init(_ keys: [NativeAIProvider: String] = [:]) {
        self.keys = keys; self.handles = keys.mapValues { _ in testAIKeyHandle }
    }
    private var handles: [NativeAIProvider: UUID] = [:]
    func key(for provider: NativeAIProvider, matching handle: UUID? = nil) -> NativeAIStoredKey? {
        guard let active = handles[provider], handle == nil || active == handle else { return nil }
        return keys[provider].map { (active, $0) }
    }
    func save(_ key: String, for provider: NativeAIProvider, handle: UUID) {
        keys[provider] = key; handles[provider] = handle
    }
    func handles(for provider: NativeAIProvider) -> Set<UUID> { Set([handles[provider]].compactMap { $0 }) }
    func remove(for provider: NativeAIProvider, handle: UUID) {
        if handles[provider] == handle { keys[provider] = nil; handles[provider] = nil }
    }
}

final class ResponseQueue: @unchecked Sendable {
    private let lock = NSLock()
    private var responses: [SecureHTTPResponse]
    init(_ responses: [SecureHTTPResponse]) { self.responses = responses }
    func next() -> SecureHTTPResponse {
        lock.lock()
        defer { lock.unlock() }
        return responses.count > 1 ? responses.removeFirst() : responses[0]
    }
}

private let schema = NativeJSONSchema.object([
    .init("blocks", .array(.object([.init("section", .string(oneOf: ["a", "b"]))])))
])

private let request = NativeAIStructuredRequest(
    model: "gpt-6.1-terra", instructions: "Select facts.", input: #"{"facts":[]}"#, schemaName: "selection",
    schema: schema, maxOutputTokens: 512)

private let storedKeys: [NativeAIProvider: String] = [
    .openAI: "sk-test-1234", .anthropic: "sk-ant-5678", .openRouter: "sk-or-9012",
]

private func json(_ value: Any, status: Int = 200, headers: [String: String] = [:]) -> SecureHTTPResponse {
    let data = (try? JSONSerialization.data(withJSONObject: value)) ?? Data()
    return SecureHTTPResponse(status: status, data: data, headers: headers)
}

private func body(_ request: SecureHTTPRequest) throws -> [String: Any] {
    let data = try #require(request.body)
    return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
}

private func client(
    _ responses: [SecureHTTPResponse], keys: [NativeAIProvider: String] = storedKeys
) -> (NativeAIClient, FXScriptedTransport, NativeAIMemoryKeys) {
    let queue = ResponseQueue(responses)
    let transport = FXScriptedTransport { _ in queue.next() }
    let store = NativeAIMemoryKeys(keys)
    return (NativeAIClient(transport: transport, keys: store, now: Date.init) { _ in }, transport, store)
}

private func openAIAnswer(_ text: String, status: String = "completed") -> [String: Any] {
    [
        "status": status, "model": "gpt-6.1-terra-2026",
        "output": [["type": "message", "content": [["type": "output_text", "text": text]]]],
        "usage": ["input_tokens": 12, "output_tokens": 4],
    ]
}

private func error(_ fields: [String: Any]) -> [String: Any] { ["type": "error", "error": fields] }

struct NativeAIRequestShapeTests {
    @Test func openAIRequestUsesResponsesWithStrictSchemaAndNoStorage() throws {
        let http = try OpenAIResponsesAdapter().generation(request, key: "sk-test-1234")
        #expect(http.method == .post && http.url.absoluteString == "https://api.openai.com/v1/responses")
        #expect(http.headers["Authorization"] == "Bearer sk-test-1234")
        #expect(!http.url.absoluteString.contains("sk-test"))
        let value = try body(http)
        #expect(value["store"] as? Bool == false)
        #expect(value["model"] as? String == request.model)
        let format = try #require((value["text"] as? [String: Any])?["format"] as? [String: Any])
        #expect(format["type"] as? String == "json_schema" && format["strict"] as? Bool == true)
        let root = try #require(format["schema"] as? [String: Any])
        #expect(root["additionalProperties"] as? Bool == false)
        #expect(root["required"] as? [String] == ["blocks"])
    }

    @Test func anthropicRequestUsesOutputConfigAndVersion() throws {
        let http = try AnthropicMessagesAdapter().generation(request, key: "sk-ant-5678")
        #expect(http.url.absoluteString == "https://api.anthropic.com/v1/messages")
        #expect(http.headers["x-api-key"] == "sk-ant-5678" && http.headers["anthropic-version"] == "2026-10-21")
        let value = try body(http)
        #expect(value["max_tokens"] as? Int == 512 && value["system"] as? String == "Select facts.")
        let format = try #require((value["output_config"] as? [String: Any])?["format"] as? [String: Any])
        #expect(format["type"] as? String == "json_schema")
        #expect(value["tools"] == nil && value["tool_choice"] == nil)
    }

    @Test func openRouterRequestFixesThePrivacyRouting() throws {
        let http = try OpenRouterChatAdapter().generation(request, key: "sk-or-9012")
        #expect(http.url.absoluteString == "https://openrouter.ai/api/v1/chat/completions")
        #expect(http.headers["Authorization"] == "Bearer sk-or-9012")
        let routing = try #require(try body(http)["provider"] as? [String: Any])
        #expect(routing["data_collection"] as? String == "deny")
        #expect(routing["zdr"] as? Bool == true && routing["allow_fallbacks"] as? Bool == false)
        #expect(routing["require_parameters"] as? Bool == true)
    }

    @Test func requestDescriptionShowsNoKeyOrBody() throws {
        let http = try OpenAIResponsesAdapter().generation(request, key: "sk-test-1234")
        #expect(String(describing: http) == "SecureHTTPRequest(POST host: api.openai.com)")
        #expect(!String(reflecting: http).contains("sk-test"))
    }
}

struct NativeAIResponseTests {
    @Test func openAICompletedAnswerGivesTheJSONAndUsage() throws {
        let response = json(openAIAnswer(#"{"blocks":[]}"#), headers: ["x-request-id": "req_1"])
        let answer = try OpenAIResponsesAdapter().parseGeneration(response)
        #expect(String(data: answer.json, encoding: .utf8) == #"{"blocks":[]}"#)
        #expect(answer.returnedModel == "gpt-6.1-terra-2026" && answer.requestID == "req_1")
        #expect(answer.usage?.inputTokens == 12 && answer.usage?.outputTokens == 4)
    }

    @Test func openAIIncompleteAnswersNeverComplete() {
        let truncated: [String: Any] = [
            "status": "incomplete", "incomplete_details": ["reason": "max_output_tokens"], "output": [],
        ]
        let filtered: [String: Any] = [
            "status": "incomplete", "incomplete_details": ["reason": "content_filter"], "output": [],
        ]
        let refusal: [String: Any] = [
            "status": "completed",
            "output": [["type": "message", "content": [["type": "refusal", "refusal": "No."]]]],
        ]
        let adapter = OpenAIResponsesAdapter()
        #expect(throws: NativeAIFailure.truncated) { try adapter.parseGeneration(json(truncated)) }
        #expect(throws: NativeAIFailure.refused) { try adapter.parseGeneration(json(filtered)) }
        #expect(throws: NativeAIFailure.refused) { try adapter.parseGeneration(json(refusal)) }
        #expect(throws: NativeAIFailure.invalidOutput) { try adapter.parseGeneration(json(openAIAnswer("not json"))) }
    }

    @Test(arguments: [
        ("max_tokens", NativeAIFailure.truncated), ("model_context_window_exceeded", .truncated),
        ("refusal", .refused), ("schema_enforcement_failed", .invalidOutput),
    ])
    func anthropicStopReasonsNeverComplete(reason: String, failure: NativeAIFailure) {
        let value: [String: Any] = ["stop_reason": reason, "content": [["type": "text", "text": "{}"]]]
        #expect(throws: failure) { try AnthropicMessagesAdapter().parseGeneration(json(value)) }
    }

    @Test func openRouterSuccessStatusWithAnErrorIsAFailure() {
        let value: [String: Any] = ["error": ["code": 402, "message": "Insufficient credits"]]
        #expect(throws: NativeAIFailure.creditExhausted) { try OpenRouterChatAdapter().parseGeneration(json(value)) }
    }

    @Test func openRouterAnswerKeepsUpstreamAndReportedCost() throws {
        let value: [String: Any] = [
            "id": "gen-1", "model": "anthropic/claude-haiku-5-5", "provider": "Anthropic",
            "choices": [["finish_reason": "stop", "message": ["content": #"{"a":1}"#]]],
            "usage": ["prompt_tokens": 10, "completion_tokens": 3, "cost": 0.00012],
        ]
        let answer = try OpenRouterChatAdapter().parseGeneration(json(value))
        #expect(answer.upstream == "Anthropic" && answer.usage?.reportedCostUSD == "0.00012")
    }

    @Test func openAIStatusesMapToActions() {
        let adapter = OpenAIResponsesAdapter()
        func failure(_ status: Int, _ code: String) -> NativeAIFailure {
            adapter.failure(status: status, body: ["error": ["code": code, "type": code]])
        }
        #expect(failure(401, "invalid_api_key") == .keyRejected)
        #expect(failure(429, "insufficient_quota") == .creditExhausted)
        #expect(failure(429, "rate_limit_exceeded") == .rateLimited)
        #expect(failure(429, "project_spend_limit_exceeded") == .spendLimit)
        #expect(failure(404, "model_not_found") == .modelUnavailable)
        #expect(failure(503, "") == .overloaded)
    }

    @Test func anthropicErrorTypesMapToActions() {
        let adapter = AnthropicMessagesAdapter()
        let spend = error(["type": "rate_limit_error", "details": ["error_code": "enforced_spend_limit_reached"]])
        #expect(adapter.failure(status: 402, body: error(["type": "billing_error"])) == .creditExhausted)
        #expect(adapter.failure(status: 429, body: spend) == .spendLimit)
        #expect(adapter.failure(status: 429, body: error(["type": "rate_limit_error"])) == .rateLimited)
        #expect(adapter.failure(status: 529, body: error(["type": "overloaded_error"])) == .overloaded)
        #expect(adapter.failure(status: 401, body: error(["type": "authentication_error"])) == .keyRejected)
    }

    @Test(arguments: [
        (402, NativeAIFailure.creditExhausted), (503, .noPermittedEndpoint), (403, .refused), (401, .keyRejected),
    ])
    func openRouterStatusesMapToActions(status: Int, failure: NativeAIFailure) {
        #expect(OpenRouterChatAdapter().failure(status: status, body: [:]) == failure)
    }
}

struct NativeAICatalogTests {
    @Test func openAICatalogKeepsTextModelsWithoutShutdown() throws {
        let listed: [[String: Any]] = [
            ["id": "gpt-6.1-terra"], ["id": "gpt-6-astra"], ["id": "gpt-6-audio"],
            ["id": "gpt-4o-2024-05-13"], ["id": "gpt-5.4-pro"], ["id": "gpt-5.5-pro"], ["id": "gpt-6.1-terra-unknown"],
            ["id": "gpt-5-pro-2025-10-06"], ["id": "gpt-6.3-astra"], ["id": "gpt-4o-2024-08-06"],
            ["id": "gpt-4o", "shutdown_date": "2026-12-01"], ["id": "text-embedding-3"], ["id": "dall-e-3"],
        ]
        let models = try OpenAIResponsesAdapter().parseCatalog(json(["object": "list", "data": listed])).models.map(
            \.id)
        #expect(models == ["gpt-6.1-terra", "gpt-6-astra", "gpt-6.3-astra", "gpt-4o-2024-08-06"])
    }

    @Test func anthropicCatalogKeepsStructuredModelsAndMarksRetention() throws {
        let structured = ["structured_outputs": ["supported": true]]
        let value: [String: Any] = [
            "data": [
                [
                    "id": "claude-haiku-5-5", "display_name": "Claude Haiku 5.5", "max_input_tokens": 1_000_000,
                    "capabilities": structured,
                ],
                ["id": "claude-fable-5-1", "display_name": "Claude Fable 5.1", "capabilities": structured],
                ["id": "claude-opus-5-6", "capabilities": structured],
                ["id": "claude-sonnet-5-6", "capabilities": structured],
                ["id": "claude-unreported", "capabilities": [:]],
                ["id": "claude-2", "capabilities": ["structured_outputs": ["supported": false]]],
            ],
            "has_more": true, "last_id": "claude-2",
        ]
        let page = try AnthropicMessagesAdapter().parseCatalog(json(value))
        #expect(
            page.models.map(\.id) == ["claude-haiku-5-5", "claude-fable-5-1", "claude-opus-5-6", "claude-sonnet-5-6"])
        #expect(page.models.map(\.requiresRetention) == [false, true, true, false])
        #expect(page.next == "claude-2")
    }

    @Test func clientPagesTheAnthropicCatalog() async throws {
        func page(_ id: String, more: Bool) -> SecureHTTPResponse {
            json([
                "data": [["id": id, "capabilities": ["structured_outputs": ["supported": true]]]],
                "has_more": more, "last_id": id,
            ])
        }
        let pages = [page("claude-haiku-5-5", more: true), page("claude-sonnet-5-5", more: false)]
        let (client, transport, _) = client(pages)
        let catalog = try await client.catalog(.anthropic, handle: testAIKeyHandle, at: Date(timeIntervalSince1970: 0))
        #expect(catalog.models.map(\.id) == ["claude-haiku-5-5", "claude-sonnet-5-5"])
        #expect(catalog.defaultModel == "claude-haiku-5-5")
        let requests = await transport.recorded()
        #expect(requests.count == 2 && requests[1].parameter("after_id") == "claude-haiku-5-5")
    }

    @Test func openRouterCatalogReadsPricesAsText() throws {
        let listed: [String: Any] = [
            "id": "openai/gpt-6.1-terra", "name": "GPT-6.1 Terra", "context_length": 400_000,
            "pricing": ["prompt": "0.00000025", "completion": "0.000002"],
            "supported_parameters": ["structured_outputs", "response_format"],
        ]
        let model = try #require(try OpenRouterChatAdapter().parseCatalog(json(["data": [listed]])).models.first)
        #expect(model.promptPriceUSD == "0.00000025" && model.contextTokens == 400_000)
        #expect(NativeAIProvider.openRouter.recipients(model: model.id) == ["openrouter", "upstream:openai"])
    }
}

struct NativeAIReviewFixTests {
    @Test(arguments: [
        ("gpt-6.1-terra", "low"), ("gpt-6.3-astra", "low"), ("gpt-5.5", "low"),
        ("gpt-4o", nil as String?),
    ])
    func openAIUsesSupportedReasoningForGenerationAndCounting(model: String, effort: String?) throws {
        let request = NativeAIStructuredRequest(
            model: model, instructions: "x", input: "{}", schemaName: "s", schema: schema)
        let adapter = OpenAIResponsesAdapter()
        let generation = try adapter.generation(request, key: "sk-test-1234")
        let count = try #require(try adapter.countRequest(request, key: "sk-test-1234"))
        for http in [generation, count] {
            let sent = try body(http)
            #expect(sent["reasoning"] as? [String: String] == effort.map { ["effort": $0] })
            let format = (sent["text"] as? [String: Any])?["format"] as? [String: Any]
            #expect(format?["strict"] as? Bool == true)
        }
        #expect(request.maxOutputTokens == NativeAIStructuredRequest.outputTokens)
    }

    @Test(arguments: ["gpt-4o-2024-05-13", "gpt-5.4-pro", "gpt-5.5-pro-2026-04-23", "gpt-6.1-terra-unknown"])
    func incompatibleOpenAIModelsCannotGenerateOrCount(model: String) {
        let request = NativeAIStructuredRequest(
            model: model, instructions: "x", input: "{}", schemaName: "s", schema: schema)
        let adapter = OpenAIResponsesAdapter()
        #expect(throws: NativeAIFailure.modelUnavailable) { try adapter.generation(request, key: "sk-test-1234") }
        #expect(throws: NativeAIFailure.modelUnavailable) { try adapter.countRequest(request, key: "sk-test-1234") }
    }

    @Test func openRouterCatalogDropsRouterAliasesAndUnknownCapability() throws {
        let structured = ["structured_outputs"]
        let listed: [[String: Any]] = [
            ["id": "openrouter/auto", "supported_parameters": structured],
            ["id": "~anthropic/claude-latest", "supported_parameters": structured],
            ["id": "meta-llama/llama-5"],
            ["id": "anthropic/claude-haiku-5-5", "supported_parameters": structured],
        ]
        let models = try OpenRouterChatAdapter().parseCatalog(json(["data": listed])).models.map(\.id)
        #expect(models == ["anthropic/claude-haiku-5-5"])
    }

    @Test func openRouterAnswerFromAnotherModelIsRejected() {
        let choice: [String: Any] = ["finish_reason": "stop", "message": ["content": "{}"]]
        let other: [String: Any] = ["model": "openai/gpt-6-luna", "choices": [choice]]
        let dated: [String: Any] = ["model": "anthropic/claude-haiku-5-5-20261001", "choices": [choice]]
        let adapter = OpenRouterChatAdapter(requested: "anthropic/claude-haiku-5-5")
        let longer: [String: Any] = ["model": "anthropic/claude-haiku-5-5-mini", "choices": [choice]]
        #expect(throws: NativeAIFailure.routeChanged) { try adapter.parseGeneration(json(other)) }
        #expect(throws: NativeAIFailure.routeChanged) { try adapter.parseGeneration(json(longer)) }
        #expect(throws: Never.self) { try adapter.parseGeneration(json(dated)) }
    }

    @Test func unknownClientErrorNeverRetries() async {
        let (client, transport, _) = client([json([:], status: 409)])
        await #expect(throws: NativeAIFailure.requestRejected) { try await client.generate(request, provider: .openAI) }
        #expect(await transport.recorded().count == 1)
    }

    @Test func anthropicLowCreditMessageIsACreditFailure() {
        let body = error(["type": "invalid_request_error", "message": "Your credit balance is too low."])
        #expect(AnthropicMessagesAdapter().failure(status: 400, body: body) == .creditExhausted)
    }

    @Test func signInKeyIsKeptWhenTheLimitReadFails() async throws {
        let (client, _, keys) = client(
            [json(["key": "sk-or-v1-minted"]), json([:], status: 500), json(["data": []])], keys: [:])
        let facts = try await client.exchangeOpenRouterCode("code-1", verifier: "verifier-1", handle: UUID())
        #expect(facts.suffix == "nted")
        #expect(await keys.key(for: .openRouter)?.secret == "sk-or-v1-minted")
    }
}

struct NativeAIClientTests {
    @Test func rateLimitWithShortHintRetriesOnce() async throws {
        let limited = json([:], status: 429, headers: ["retry-after": "2"])
        let (client, transport, _) = client([limited, json(openAIAnswer("{}"))])
        _ = try await client.generate(request, provider: .openAI)
        #expect(await transport.recorded().count == 2)
    }

    @Test func creditFailureNeverRetries() async {
        let (client, transport, _) = client([json(["error": ["code": "insufficient_quota"]], status: 429)])
        await #expect(throws: NativeAIFailure.creditExhausted) {
            try await client.generate(request, provider: .openAI)
        }
        #expect(await transport.recorded().count == 1)
    }

    @Test func longRetryHintIsReportedNotWaited() async {
        let (client, transport, _) = client([json([:], status: 429, headers: ["retry-after": "120"])])
        await #expect(throws: NativeAIFailure.rateLimited) { try await client.generate(request, provider: .openAI) }
        #expect(await transport.recorded().count == 1)
    }

    @Test func missingKeySendsNothing() async {
        let (client, transport, _) = client([json([:])], keys: [:])
        await #expect(throws: NativeAIFailure.missingKey) { try await client.generate(request, provider: .anthropic) }
        #expect(await transport.recorded().isEmpty)
    }

    @Test func rejectedReplacementKeepsThePreviousKey() async throws {
        let (client, _, keys) = client([json(["error": ["code": "invalid_api_key"]], status: 401)])
        await #expect(throws: NativeAIFailure.keyRejected) {
            try await client.connect(key: "sk-new-key-0000", provider: .openAI, handle: UUID())
        }
        #expect(await keys.key(for: .openAI)?.secret == "sk-test-1234")
    }

    @Test func acceptedKeyIsStoredAndShowsOnlyItsEnd() async throws {
        let (client, transport, keys) = client(
            [json(["data": ["limit": 10, "limit_remaining": 7.5]]), json(["data": []])], keys: [:])
        let handle = UUID()
        let facts = try await client.connect(key: "  sk-or-v1-abcd  ", provider: .openRouter, handle: handle)
        #expect(facts.suffix == "abcd" && facts.limitUSD == "10" && facts.remainingUSD == "7.5")
        #expect(facts.verifiedCatalog?.credentialHandle == handle)
        #expect(await keys.key(for: .openRouter)?.secret == "sk-or-v1-abcd")
        #expect(await transport.recorded().first?.url.absoluteString == "https://openrouter.ai/api/v1/key")
    }

    @Test func signInExchangeStoresTheReturnedKey() async throws {
        let (client, transport, keys) = client(
            [json(["key": "sk-or-v1-from-oauth"]), json(["data": ["limit": NSNull()]]), json(["data": []])], keys: [:])
        let facts = try await client.exchangeOpenRouterCode("code-1", verifier: "verifier-1", handle: UUID())
        #expect(facts.suffix == "auth")
        #expect(await keys.key(for: .openRouter)?.secret == "sk-or-v1-from-oauth")
        let exchange = try #require(await transport.recorded().first)
        #expect(try body(exchange)["code_verifier"] as? String == "verifier-1")
    }

    @Test func rejectedSignInCodeStoresNothing() async {
        let (client, _, keys) = client([json([:], status: 403)], keys: [:])
        await #expect(throws: NativeAIFailure.signInFailed) {
            try await client.exchangeOpenRouterCode("code-1", verifier: "verifier-1", handle: UUID())
        }
        #expect(await keys.key(for: .openRouter) == nil)
    }

    @Test func retryWaitFollowsTheHint() {
        #expect(NativeAIClient.retryWait(nil) == .seconds(1))
        #expect(NativeAIClient.retryWait("3") == .seconds(3))
        #expect(NativeAIClient.retryWait("30") == nil)
        #expect(NativeAIClient.retryWait("soon") == nil)
    }
}

#if os(macOS)
    struct NativeAIKeychainTests {
        @Test func keyIsReplacedAndRemovedOnThisDeviceOnly() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let service = "dev.po4yka.veyrandi.tests.ai.\(UUID().uuidString.lowercased())"
            let old = UUID(), current = UUID()
            let store = NativeAIKeychain(service: service, fileKeychain: try keychain.open()) { _ in current }
            #expect(try await store.key(for: .anthropic, matching: nil) == nil)
            try await store.save("sk-ant-first-1111", for: .anthropic, handle: old)
            try await store.save("sk-ant-second-2222", for: .anthropic, handle: current)
            #expect(try await store.key(for: .anthropic, matching: old) == nil)
            #expect(try await store.key(for: .anthropic, matching: current)?.secret == "sk-ant-second-2222")
            #expect(try await store.key(for: .anthropic, matching: nil)?.secret == "sk-ant-second-2222")
            #expect(try await store.key(for: .openAI, matching: nil) == nil)
            #expect(try await store.handles(for: .anthropic) == [old, current])
            let otherStore = NativeAIKeychain(service: service + ".example", fileKeychain: try keychain.open()) { _ in
                old
            }
            try await otherStore.save("sk-ant-example-3333", for: .anthropic, handle: old)
            try await store.remove(for: .anthropic, handle: old)
            #expect(try await otherStore.key(for: .anthropic, matching: old)?.secret == "sk-ant-example-3333")
            #expect(try await store.handles(for: .anthropic) == [current])
            try await store.remove(for: .anthropic, handle: current)
            #expect(try await store.key(for: .anthropic, matching: nil) == nil)
            await #expect(throws: NativeAIFailure.keyRejected) {
                try await store.save("short", for: .openAI, handle: UUID())
            }
        }
    }
#endif
