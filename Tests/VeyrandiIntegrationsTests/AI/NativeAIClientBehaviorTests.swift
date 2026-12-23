import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@testable import VeyrandiIntegrations

private actor FailingTransport: SecureHTTPTransport {
    private let error: any Error
    private(set) var sends = 0
    init(_ error: any Error) { self.error = error }
    func send(_ request: SecureHTTPRequest) throws -> SecureHTTPResponse {
        sends += 1
        throw error
    }
}

private struct LockedKeys: NativeAIKeyStore {
    let error: any Error
    func key(for provider: NativeAIProvider, matching handle: UUID?) throws -> NativeAIStoredKey? { throw error }
    func save(_ key: String, for provider: NativeAIProvider, handle: UUID) throws { throw error }
    func handles(for provider: NativeAIProvider) throws -> Set<UUID> { throw error }
    func remove(for provider: NativeAIProvider, handle: UUID) throws { throw error }
}

private struct KeychainLocked: Error {}

private let request = NativeAIStructuredRequest(
    model: "claude-haiku-5-5", instructions: "Select facts.", input: #"{"facts":[]}"#, schemaName: "selection",
    schema: .object([.init("ok", .boolean)]), maxOutputTokens: 512)

private func json(_ value: Any, status: Int = 200, headers: [String: String] = [:]) -> SecureHTTPResponse {
    let data = (try? JSONSerialization.data(withJSONObject: value)) ?? Data()
    return SecureHTTPResponse(status: status, data: data, headers: headers)
}

private func scripted(
    _ responses: [SecureHTTPResponse], keys: [NativeAIProvider: String] = [.anthropic: "sk-ant-5678"]
) -> (NativeAIClient, FXScriptedTransport, NativeAIMemoryKeys) {
    let queue = ResponseQueue(responses)
    let transport = FXScriptedTransport { _ in queue.next() }
    let store = NativeAIMemoryKeys(keys)
    return (NativeAIClient(transport: transport, keys: store, now: Date.init) { _ in }, transport, store)
}

private func structured(_ id: String) -> [String: Any] {
    ["id": id, "capabilities": ["structured_outputs": ["supported": true]]]
}

struct NativeAIClientTransportTests {
    @Test(arguments: [
        (SecureHTTPError.timedOut, NativeAIFailure.timedOut), (.offline, .offline), (.transport, .connectionLost),
        (.invalidRequest, .requestRejected), (.responseTooLarge, .invalidOutput), (.invalidResponse, .invalidOutput),
    ])
    func transportErrorBecomesAProviderFailure(error: SecureHTTPError, expected: NativeAIFailure) async {
        let transport = FailingTransport(error)
        let client = NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.anthropic: "sk-ant-5678"]), now: Date.init
        ) { _ in
        }
        await #expect(throws: expected) { try await client.generate(request, provider: .anthropic) }
        #expect(await transport.sends == 1)
    }

    @Test func cancellationInTheTransportIsReportedAsCancelled() async {
        let transport = FailingTransport(CancellationError())
        let client = NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.openAI: "sk-test-1234"]), now: Date.init
        ) { _ in }
        await #expect(throws: NativeAIFailure.cancelled) { try await client.account(.openAI) }
    }

    @Test func cancelledTaskSendsNothing() async {
        let (client, transport, _) = scripted([json([:])])
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await client.generate(request, provider: .anthropic)
        }
        await #expect(throws: NativeAIFailure.cancelledBeforeSend) { try await task.value }
        #expect(await transport.recorded().isEmpty)
    }

    @Test func cancellationDuringTheRetryWaitStopsTheRetry() async {
        let queue = ResponseQueue([SecureHTTPResponse(status: 529, data: Data(), headers: ["retry-after": "2"])])
        let transport = FXScriptedTransport { _ in
            withUnsafeCurrentTask { $0?.cancel() }
            return queue.next()
        }
        let client = NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.anthropic: "sk-ant-5678"]), now: Date.init)
        let task = Task { try await client.generate(request, provider: .anthropic) }
        await #expect(throws: NativeAIFailure.cancelledBeforeSend) { try await task.value }
        #expect(await transport.recorded().count == 1)
    }

    @Test func overloadedServerWithoutAHintRetriesOnceAfterOneSecond() async throws {
        let waits = WaitLog()
        let queue = ResponseQueue([
            json(["error": ["type": "overloaded_error"]], status: 529),
            json(["stop_reason": "end_turn", "content": [["type": "text", "text": "{}"]]]),
        ])
        let transport = FXScriptedTransport { _ in queue.next() }
        let client = NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.anthropic: "sk-ant-5678"]), now: Date.init
        ) {
            await waits.add($0)
        }
        _ = try await client.generate(request, provider: .anthropic)
        #expect(await waits.values == [.seconds(1)])
        #expect(await transport.recorded().count == 2)
    }

    @Test func negativeRetryHintIsNotWaited() {
        #expect(NativeAIClient.retryWait("-1") == nil)
        #expect(NativeAIClient.retryWait(" 10 ") == .seconds(10))
        #expect(NativeAIClient.retryWait("11") == nil)
    }
}

private actor WaitLog {
    private(set) var values: [Duration] = []
    func add(_ value: Duration) { values.append(value) }
}

struct NativeAIClientKeyTests {
    @Test func unreadableKeyStoreIsUnavailableAndSendsNothing() async {
        let (_, transport, _) = scripted([json([:])])
        let client = NativeAIClient(
            transport: transport, keys: LockedKeys(error: KeychainLocked()), now: Date.init
        ) { _ in
        }
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) {
            try await client.generate(request, provider: .openAI)
        }
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) { try await client.account(.anthropic) }
        #expect(await transport.recorded().isEmpty)
    }

    @Test func keyStoreFailureThatIsAProviderFailureIsKept() async {
        let (_, transport, _) = scripted([json([:])])
        let client = NativeAIClient(
            transport: transport, keys: LockedKeys(error: NativeAIFailure.keyRejected), now: Date.init
        ) { _ in }
        await #expect(throws: NativeAIFailure.keyRejected) {
            try await client.catalog(.anthropic, handle: testAIKeyHandle, at: Date())
        }
    }

    @Test(arguments: ["short", "sk-with space-1234", String(repeating: "k", count: 513)])
    func malformedKeyIsRejectedBeforeAnyRequest(key: String) async {
        let (client, transport, keys) = scripted([json([:])], keys: [:])
        await #expect(throws: NativeAIFailure.keyRejected) {
            try await client.connect(key: key, provider: .anthropic, handle: UUID())
        }
        #expect(await transport.recorded().isEmpty)
        #expect(await keys.key(for: .anthropic) == nil)
    }

    @Test(arguments: [
        (NativeAIProvider.anthropic, "sk-ant-fixture"), (.openAI, "sk-proj-fixture"),
        (.openAI, "sk-svcacct-fixture"), (.openAI, "sk-admin-fixture"), (.openRouter, "sk-or-v1-fixture"),
    ])
    func knownForeignKeyNeverLeavesTheDevice(owner: NativeAIProvider, key: String) async {
        for provider in NativeAIProvider.allCases where provider != owner {
            let (client, transport, keys) = scripted([], keys: [:])
            let rejection: NativeAIFailure = provider == .chatGPTPlan ? .permissionDenied : .keyProviderMismatch
            await #expect(throws: rejection) {
                try await client.connect(key: " " + key + " ", provider: provider, handle: UUID())
            }
            #expect(await transport.recorded().isEmpty)
            #expect(await keys.key(for: provider) == nil)
        }
    }

    @Test(arguments: [NativeAIProvider.openAI, .anthropic, .openRouter])
    func unrecognizedFormatIsVerifiedOnlyAtTheDisplayedHost(provider: NativeAIProvider) async throws {
        let (client, transport, _) = scripted([json([:], status: 401)], keys: [:])
        await #expect(throws: NativeAIFailure.keyRejected) {
            try await client.connect(key: "future-format-0042", provider: provider, handle: UUID())
        }
        #expect(await transport.recorded().map { $0.url.host() } == [provider.apiHost])
    }

    @Test func acceptedAnthropicKeyIsCheckedWithAFreeModelRead() async throws {
        let (client, transport, keys) = scripted(
            [json(["data": [structured("claude-haiku-5-5")], "has_more": false])], keys: [:])
        let facts = try await client.connect(key: "sk-ant-new-0042", provider: .anthropic, handle: UUID())
        #expect(facts == .init(suffix: "0042"))
        #expect(await keys.key(for: .anthropic)?.secret == "sk-ant-new-0042")
        let check = try #require(await transport.recorded().first)
        #expect(check.method == .get && check.url.absoluteString == "https://api.anthropic.com/v1/models?limit=1")
        #expect(check.headers["x-api-key"] == "sk-ant-new-0042" && check.body == nil)
    }

    @Test(arguments: [NativeAIProvider.openAI, .anthropic])
    func captureNeverSendsWithAReplacedOrRemovedKey(provider: NativeAIProvider) async throws {
        let empty = provider == .openAI ? json(["object": "list", "data": []]) : json(["has_more": false, "data": []])
        let (client, transport, _) = scripted([empty, empty, json(["input_tokens": 11])])
        let original = UUID(), replacement = UUID()
        let model = try #require(provider.defaultModel)
        _ = try await client.connect(key: "sk-original-1234", provider: provider, handle: original)
        let stale = CloudCaptureExtractor(
            service: client, provider: provider, model: model, credentialHandle: original)
        _ = try await client.connect(key: "demo1234", provider: provider, handle: replacement)
        let input = try NativeCaptureInput(
            source: .text, text: "Coffee 4.50", today: .init(year: 2026, month: 11, day: 23), localeIdentifier: "en_US")
        await #expect(throws: NativeCaptureFailure.cloudCredentialChanged) { try await stale.extract(input) }
        await #expect(throws: NativeCaptureFailure.cloudCredentialChanged) { try await stale.countInputTokens(input) }
        #expect(await transport.recorded().count == 2)
        let fresh = CloudCaptureExtractor(
            service: client, provider: provider, model: model, credentialHandle: replacement)
        #expect(try await fresh.countInputTokens(input) == 11)
        try await client.removeKey(provider, handle: replacement)
        await #expect(throws: NativeCaptureFailure.cloudCredentialChanged) { try await fresh.extract(input) }
        await #expect(throws: NativeCaptureFailure.cloudCredentialChanged) { try await fresh.countInputTokens(input) }
        #expect(await transport.recorded().count == 3)
    }

    @Test(arguments: [NativeAIProvider.openAI, .anthropic, .openRouter])
    func malformedModelListsCannotReplaceAKeyOrBecomeACatalog(provider: NativeAIProvider) async {
        let envelope: [String: Any] = provider == .openAI ? ["object": "list"] : ["has_more": false]
        let invalidPages = [
            SecureHTTPResponse(status: 200, data: Data()), SecureHTTPResponse(status: 200, data: Data("<html>".utf8)),
            json(envelope), json(envelope.merging(["data": ["invalid"]]) { $1 }),
            json(envelope.merging(["data": [["id": "valid"], ["display_name": "Missing ID"]]]) { $1 }),
        ]
        for page in invalidPages {
            let (client, _, keys) = scripted([page, page], keys: [provider: "sk-original-1234"])
            await #expect(throws: NativeAIFailure.invalidOutput) {
                try await client.connect(key: "test-key-2", provider: provider, handle: UUID())
            }
            #expect(await keys.key(for: provider)?.secret == "sk-original-1234")
            await #expect(throws: NativeAIFailure.invalidOutput) {
                try await client.catalog(provider, handle: testAIKeyHandle, at: Date())
            }
        }
    }

    @Test(arguments: [true, false])
    func invalidOpenRouterDetailsKeepTheActiveKey(signIn: Bool) async {
        let account = json(["data": ["usage": 1]])
        let invalid = [
            [json(["data": [:]])], [json(["data": ["usage": true]])], [json(["data": ["limit": "bad"]])],
            [account, SecureHTTPResponse(status: 200, data: Data())], [account, json(["data": [["id": " "]]])],
            [account, json(["data": [["id": "m", "supported_parameters": "invalid"]]])],
        ]
        for pages in invalid {
            let responses = signIn ? [json(["key": "demo4321"])] + pages : pages
            let (client, _, keys) = scripted(responses, keys: [.openRouter: "sk-or-original"])
            await #expect(throws: NativeAIFailure.invalidOutput) {
                if signIn {
                    _ = try await client.exchangeOpenRouterCode("code", verifier: "verifier", handle: UUID())
                } else {
                    _ = try await client.connect(key: "sk-or-new-001", provider: .openRouter, handle: UUID())
                }
            }
            #expect(await keys.key(for: .openRouter)?.handle == testAIKeyHandle)
            #expect(await keys.key(for: .openRouter)?.secret == "sk-or-original")
        }
    }

    @Test func accountReadsTheStoredKeyAndNeverRetries() async throws {
        let (client, transport, _) = scripted([json([:], status: 529)])
        await #expect(throws: NativeAIFailure.overloaded) { try await client.account(.anthropic) }
        #expect(await transport.recorded().count == 1)
        let (ready, _, _) = scripted([json(["has_more": false, "data": []])])
        #expect(try await ready.account(.anthropic) == .init(suffix: "5678"))
    }

    @Test func removedKeyIsNoLongerSent() async throws {
        let (client, transport, keys) = scripted([json([:])])
        let handle = UUID()
        await keys.save("sk-ant-current-key", for: .anthropic, handle: handle)
        try await client.removeKey(.anthropic, handle: handle)
        #expect(await keys.key(for: .anthropic) == nil)
        await #expect(throws: NativeAIFailure.missingKey) { try await client.account(.anthropic) }
        #expect(await transport.recorded().isEmpty)
    }
}

struct NativeOpenRouterCredentialTests {
    @Test func usageReadsUseOnlyTheReviewedKey() async throws {
        let (client, transport, keys) = scripted([json(["data": ["usage": 1.25]])], keys: [.openRouter: "sk-or-1234"])
        let service: any NativeAIService = client
        #expect(try await service.account(.openRouter, matching: testAIKeyHandle).usageUSD == "1.25")
        await keys.save("sk-or-new-1234", for: .openRouter, handle: UUID())
        await #expect(throws: NativeAIFailure.missingKey) {
            try await service.account(.openRouter, matching: testAIKeyHandle)
        }
        #expect(await transport.recorded().count == 1)
    }

    @MainActor @Test func aFailedReplacementKeepsTheSelectedModelAndCatalog() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-ai-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SwiftDataAIPreferencesStore(storeURL: folder.appending(path: "ai.sqlite"))
        let model = "anthropic/claude-haiku-5-5"
        let listed: [String: Any] = ["id": model, "supported_parameters": ["structured_outputs"]]
        let account = json(["data": ["usage": 0]])
        let (client, transport, keys) = scripted(
            [account, json(["data": [listed]]), account, SecureHTTPResponse(status: 200, data: Data())], keys: [:])
        let session = NativeAISettingsSession(store: store, service: client, now: Date.init)
        #expect(await session.connect(key: "sk-or-first-1234", provider: .openRouter))
        #expect(await session.chooseModel(model, for: .openRouter))
        let saved = try await store.read()
        let catalog = try #require(session.catalogs[.openRouter])
        #expect(await transport.recorded().count == 2)
        #expect(await session.connect(key: "demo5678", provider: .openRouter) == false)
        #expect(session.failure == .invalidOutput)
        #expect(session.preferences == saved)
        #expect(session.catalogs[.openRouter] == catalog)
        #expect(try await store.read() == saved)
        #expect(try await store.catalog(for: .openRouter, matching: catalog.credentialHandle) == catalog)
        #expect(await keys.key(for: .openRouter)?.handle == catalog.credentialHandle)
    }
}

struct NativeAIClientCatalogPagingTests {
    @Test func keyRemovalAfterTheFirstPageStopsCatalogRequests() async {
        let keys = NativeAIMemoryKeys([.anthropic: "test-only"])
        let transport = RemovingKeyAfterPage(keys: keys)
        let client = NativeAIClient(transport: transport, keys: keys, now: Date.init)
        await #expect(throws: NativeAIFailure.missingKey) {
            try await client.catalog(.anthropic, handle: testAIKeyHandle, at: Date())
        }
        #expect(await transport.sends == 1)
    }

    @Test func repeatedCursorNeverConfirmsAPartialCatalog() async {
        func page(_ cursor: String) -> SecureHTTPResponse {
            json(["data": [structured(cursor)], "has_more": true, "last_id": cursor])
        }
        let (client, transport, _) = scripted([page("first"), page("second"), page("first")])
        await #expect(throws: NativeAIFailure.incompleteCatalog) {
            try await client.catalog(.anthropic, handle: testAIKeyHandle, at: Date())
        }
        let requests = await transport.recorded()
        #expect(requests.map { $0.parameter("after_id") } == [nil, "first", "second"])
    }

    @Test(arguments: [false, true])
    func onlyAFinalPageCanConfirmTheCatalogAtThePageLimit(hasMore: Bool) async throws {
        let counter = PageCounter()
        let transport = FXScriptedTransport { _ in
            let page = counter.next()
            return json([
                "data": [structured("model-\(page)"), structured("common")],
                "has_more": page < NativeAIClient.catalogPageLimit || hasMore, "last_id": "model-\(page)",
            ])
        }
        let client = NativeAIClient(
            transport: transport, keys: NativeAIMemoryKeys([.anthropic: "test-only"]), now: Date.init)
        let instant = Date(timeIntervalSince1970: 0)
        if hasMore {
            await #expect(throws: NativeAIFailure.incompleteCatalog) {
                try await client.catalog(.anthropic, handle: testAIKeyHandle, at: instant)
            }
        } else {
            let catalog = try await client.catalog(.anthropic, handle: testAIKeyHandle, at: instant)
            #expect(catalog.models.count == NativeAIClient.catalogPageLimit + 1)
            #expect(catalog.models.filter { $0.id == "common" }.count == 1)
            #expect(catalog.fetchedAt == instant && catalog.credentialHandle == testAIKeyHandle)
        }
        #expect(await transport.recorded().count == NativeAIClient.catalogPageLimit)
    }
}

private actor RemovingKeyAfterPage: SecureHTTPTransport {
    let keys: NativeAIMemoryKeys
    private(set) var sends = 0
    init(keys: NativeAIMemoryKeys) { self.keys = keys }

    func send(_ request: SecureHTTPRequest) async -> SecureHTTPResponse {
        sends += 1
        await keys.remove(for: .anthropic, handle: testAIKeyHandle)
        return json(["data": [structured("first")], "has_more": true, "last_id": "first"])
    }
}

private final class PageCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var page = 0
    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        page += 1
        return page
    }
}

struct AnthropicMessagesAdapterBehaviorTests {
    private let adapter = AnthropicMessagesAdapter()

    @Test func answerJoinsTheTextBlocksAndReadsUsage() throws {
        let value: [String: Any] = [
            "stop_reason": "end_turn", "model": "claude-haiku-5-5-20261001",
            "content": [
                ["type": "thinking", "thinking": "ignored"], ["type": "text", "text": #"{"blocks":"#],
                ["type": "text", "text": "[]}"],
            ],
            "usage": ["input_tokens": 321, "output_tokens": 40],
        ]
        let answer = try adapter.parseGeneration(json(value, headers: ["request-id": "req_017"]))
        #expect(String(data: answer.json, encoding: .utf8) == #"{"blocks":[]}"#)
        #expect(answer.returnedModel == "claude-haiku-5-5-20261001" && answer.requestID == "req_017")
        #expect(answer.usage == NativeAIUsage(inputTokens: 321, outputTokens: 40))
    }

    @Test func answerWithoutUsageOrTextIsInvalid() throws {
        let bare = try adapter.parseGeneration(json(["content": [["type": "text", "text": "{}"]]]))
        #expect(bare.usage == nil && bare.returnedModel == nil && bare.requestID == nil)
        #expect(throws: NativeAIFailure.invalidOutput) { try adapter.parseGeneration(json(["content": []])) }
        #expect(throws: NativeAIFailure.invalidOutput) {
            try adapter.parseGeneration(json(["stop_reason": "end_turn"]))
        }
        #expect(throws: NativeAIFailure.truncated) {
            try adapter.parseGeneration(json(["stop_reason": "pause_turn", "content": []]))
        }
    }

    @Test func failedGenerationStatusIsClassified() {
        #expect(throws: NativeAIFailure.keyRejected) {
            try adapter.parseGeneration(
                json(["type": "error", "error": ["type": "authentication_error"]], status: 401))
        }
    }

    @Test func retiredModelsAreFiltered() throws {
        let retired = try adapter.parseCatalog(
            json([
                "data": [
                    [
                        "id": "claude-3", "lifecycle": "retired",
                        "capabilities": ["structured_outputs": ["supported": true]],
                    ]
                ],
                "has_more": false,
            ]))
        #expect(retired.models.isEmpty && retired.next == nil)
    }

    @Test func listedModelWithoutANameUsesItsIdentifier() throws {
        let page = try adapter.parseCatalog(json(["has_more": false, "data": [structured("claude-mythos-5-1")]]))
        let model = try #require(page.models.first)
        #expect(model.displayName == "claude-mythos-5-1" && model.contextTokens == nil && model.requiresRetention)
    }

    @Test func accountCheckShowsOnlyTheKeyEndAndFailsOnRejection() throws {
        #expect(
            try adapter.parseAccount(json(["data": [], "has_more": false]), key: "sk-ant-abcdef")
                == .init(suffix: "cdef"))
        #expect(throws: NativeAIFailure.permissionDenied) {
            try adapter.parseAccount(json([:], status: 403), key: "sk-ant-abcdef")
        }
        let check = try adapter.accountRequest(key: "sk-ant-abcdef")
        #expect(!check.url.absoluteString.contains("sk-ant"))
        #expect(check.headers["anthropic-version"] == "2026-10-21")
    }

    @Test(arguments: [
        ("permission_error", 400, NativeAIFailure.permissionDenied), ("not_found_error", 400, .modelUnavailable),
        ("timeout_error", 500, .timedOut), ("invalid_request_error", 500, .requestRejected),
        ("request_too_large", 500, .requestRejected), ("api_error", 500, .serverError),
    ])
    func errorTypeDecidesTheFailure(type: String, status: Int, expected: NativeAIFailure) {
        #expect(adapter.failure(status: status, body: ["error": ["type": type]]) == expected)
    }

    @Test(arguments: [
        (401, NativeAIFailure.keyRejected), (403, .permissionDenied), (404, .modelUnavailable),
        (402, .creditExhausted), (429, .rateLimited), (529, .overloaded), (504, .timedOut), (400, .requestRejected),
        (413, .requestRejected), (499, .requestRejected), (500, .serverError), (503, .serverError),
    ])
    func statusWithoutAnErrorTypeDecidesTheFailure(status: Int, expected: NativeAIFailure) {
        #expect(adapter.failure(status: status, body: [:]) == expected)
    }
}
