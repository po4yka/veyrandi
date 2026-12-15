public import Foundation
public import VeyrandiApplication

public actor NativeAIClient: NativeAIService {
    static let longestRetryWait: Duration = .seconds(10)
    static let catalogPageLimit = 10

    private static let livePlan = Result {
        ChatGPTPlanSession(transport: SecureURLSessionTransport(limits: try SecureTransportLimits(timeout: 60)))
    }
    let plan: ChatGPTPlanSession
    private let transport: any SecureHTTPTransport
    private let keys: any NativeAIKeyStore
    private let sleep: @Sendable (Duration) async throws -> Void
    let now: @Sendable () -> Date

    public init(transport: any SecureHTTPTransport, keys: any NativeAIKeyStore, now: @escaping @Sendable () -> Date) {
        self.init(transport: transport, keys: keys, now: now) { try await Task.sleep(for: $0) }
    }

    init(
        transport: any SecureHTTPTransport, keys: any NativeAIKeyStore,
        plan: ChatGPTPlanSession? = nil, now: @escaping @Sendable () -> Date,
        sleep: @escaping @Sendable (Duration) async throws -> Void
    ) {
        self.plan = plan ?? ChatGPTPlanSession(transport: transport)
        self.transport = transport; self.keys = keys; self.now = now; self.sleep = sleep
    }

    public static func live(
        keys: any NativeAIKeyStore, namespace: UUID? = nil, now: @escaping @Sendable () -> Date
    ) throws -> NativeAIClient {
        let transport = SecureURLSessionTransport(limits: try SecureTransportLimits(timeout: 60))
        let plan =
            try namespace.map {
                ChatGPTPlanSession(transport: transport, vault: ChatGPTPlanVault(namespace: $0))
            } ?? livePlan.get()
        return NativeAIClient(transport: transport, keys: keys, plan: plan, now: now) { try await Task.sleep(for: $0) }
    }

    static func adapter(_ provider: NativeAIProvider, model: String? = nil) -> any NativeAIAdapter {
        switch provider {
        case .chatGPTPlan: OpenAIResponsesAdapter(provider: .chatGPTPlan)
        case .openAI: OpenAIResponsesAdapter()
        case .anthropic: AnthropicMessagesAdapter()
        case .openRouter: OpenRouterChatAdapter(requested: model)
        }
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse {
        if provider == .chatGPTPlan { return try await generate(request, provider: provider) { _ in } }
        let adapter = Self.adapter(provider, model: request.model)
        let key = try await storedKey(provider, matching: request.credentialHandle)
        let http = try adapter.generation(request, key: key.secret)
        return try await adapter.parseGeneration(send(http, adapter: adapter, retryWith: key))
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async throws -> NativeAIStructuredResponse {
        let adapter = Self.adapter(provider, model: request.model)
        if provider == .chatGPTPlan && request.credentialHandle == nil { throw NativeAIFailure.routeChanged }
        let key = try await storedKey(provider, matching: request.credentialHandle)
        let http = try adapter.streamGeneration(request, key: key.secret)
        let (chunks, feed) = AsyncStream<Data>.makeStream()
        let reader = Task {
            var events = NativeAIEventStream()
            var text = ""
            for await chunk in chunks {
                for event in events.append(chunk) {
                    guard let delta = adapter.streamDelta(event), !delta.isEmpty else { continue }
                    text += delta
                    await partial(text)
                }
            }
        }
        let response: SecureHTTPResponse
        do {
            response = try await send(
                http, adapter: adapter, retryWith: provider == .chatGPTPlan ? nil : key, received: { feed.yield($0) })
        } catch {
            feed.finish(); reader.cancel()
            throw error
        }
        feed.finish()
        await reader.value
        var events = NativeAIEventStream()
        let all = events.append(response.data) + events.finish()
        let text = all.compactMap { adapter.streamDelta($0) }.joined()
        let body = try adapter.streamResponse(all, text: text)
        return try adapter.parseGeneration(body: body, headers: response.headers)
    }

    public func countInputTokens(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> Int? {
        guard provider.countsTokens else { return nil }
        let adapter = Self.adapter(provider, model: request.model)
        let key = try await storedKey(provider, matching: request.credentialHandle)
        guard let http = try adapter.countRequest(request, key: key.secret) else { return nil }
        return try adapter.parseCount(await send(http, adapter: adapter, retryWith: key))
    }

    public func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws
        -> NativeAIAccountFacts
    {
        guard provider != .chatGPTPlan else { throw NativeAIFailure.permissionDenied }
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        try Self.validate(key, for: provider)
        let adapter = Self.adapter(provider)
        let facts = try adapter.parseAccount(
            await send(adapter.accountRequest(key: key), adapter: adapter), key: key)
        if provider == .openRouter {
            return try await saveOpenRouterKey(key, handle: handle, facts: facts)
        }
        try await keys.save(key, for: provider, handle: handle)
        return facts
    }

    public func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        try await readAccount(provider, matching: nil)
    }

    public func account(_ provider: NativeAIProvider, matching handle: UUID) async throws -> NativeAIAccountFacts {
        try await readAccount(provider, matching: handle)
    }

    private func readAccount(
        _ provider: NativeAIProvider, matching handle: UUID?
    ) async throws -> NativeAIAccountFacts {
        let adapter = Self.adapter(provider)
        let key = try await storedKey(provider, matching: handle)
        let response = try await send(adapter.accountRequest(key: key.secret), adapter: adapter)
        if let handle {
            guard try await storedKey(provider, matching: handle).secret == key.secret else {
                throw NativeAIFailure.routeChanged
            }
        }
        return try adapter.parseAccount(response, key: key.secret)
    }

    public func storedHandles(_ provider: NativeAIProvider) async throws -> Set<UUID> {
        try await keys.handles(for: provider)
    }

    public func removeKey(_ provider: NativeAIProvider, handle: UUID) async throws {
        try await keys.remove(for: provider, handle: handle)
    }

    public func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws
        -> NativeAIModelCatalog
    {
        let adapter = Self.adapter(provider)
        var models: [NativeAIModelDescriptor] = []
        var seen = Set<String>()
        var cursors: Set<String> = []
        var cursor: String?
        for _ in 0..<Self.catalogPageLimit {
            let key = try await storedKey(provider, matching: handle)
            let pageCursor = cursor
            let request = try adapter.catalogRequest(key: key.secret, after: pageCursor)
            let page = try adapter.parseCatalog(
                await send(
                    request, adapter: adapter, retryWith: key,
                    renewedPlanRequest: { try adapter.catalogRequest(key: $0, after: pageCursor) }))
            models.append(contentsOf: page.models.filter { seen.insert($0.id).inserted })
            guard let next = page.next else {
                return .init(
                    provider: provider, models: models, fetchedAt: instant, credentialHandle: handle)
            }
            guard cursors.insert(next).inserted else { throw NativeAIFailure.incompleteCatalog }
            cursor = next
        }
        throw NativeAIFailure.incompleteCatalog
    }
}

extension NativeAIClient {
    public func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) async throws
        -> NativeAIAccountFacts
    {
        let adapter = OpenRouterChatAdapter()
        let response = try await transmit(adapter.exchangeRequest(code: code, verifier: verifier))
        let key = try adapter.parseExchange(response)
        try Self.validate(key, for: .openRouter)
        let facts: NativeAIAccountFacts
        do {
            let account = try await send(adapter.accountRequest(key: key), adapter: adapter)
            facts = try adapter.parseAccount(account, key: key)
        } catch NativeAIFailure.serverError {
            guard try await keys.key(for: .openRouter, matching: nil) == nil else { throw NativeAIFailure.serverError }
            facts = .init(suffix: OpenRouterChatAdapter.suffix(key))
        }
        return try await saveOpenRouterKey(key, handle: handle, facts: facts)
    }

    private func saveOpenRouterKey(
        _ key: String, handle: UUID, facts: NativeAIAccountFacts
    ) async throws -> NativeAIAccountFacts {
        let adapter = OpenRouterChatAdapter()
        let request = try adapter.catalogRequest(key: key, after: nil)
        let page = try adapter.parseCatalog(await send(request, adapter: adapter))
        var checked = facts
        checked.verifiedCatalog = .init(
            provider: .openRouter, models: page.models, fetchedAt: now(), credentialHandle: handle)
        try await keys.save(key, for: .openRouter, handle: handle)
        return checked
    }

    private static func validate(_ key: String, for provider: NativeAIProvider) throws {
        guard NativeAIKeychain.isWellFormed(key) else { throw NativeAIFailure.keyRejected }
        let owner: NativeAIProvider
        if key.hasPrefix("sk-ant-") {
            owner = .anthropic
        } else if key.hasPrefix("sk-or-") {
            owner = .openRouter
        } else if ["sk-proj-", "sk-svcacct-", "sk-admin-"].contains(where: key.hasPrefix) {
            owner = .openAI
        } else {
            return
        }
        guard provider == owner else { throw NativeAIFailure.keyProviderMismatch }
    }

    private func storedKey(
        _ provider: NativeAIProvider, matching handle: UUID? = nil
    ) async throws -> NativeAIStoredKey {
        if provider == .chatGPTPlan { return try await plan.token(expected: handle, now: now) }
        let stored: NativeAIStoredKey?
        do { stored = try await keys.key(for: provider, matching: handle) } catch let error as NativeAIFailure {
            throw error
        } catch {
            throw NativeAIFailure.keyStoreUnavailable
        }
        guard let stored else { throw NativeAIFailure.missingKey }
        return stored
    }

}

extension NativeAIClient {
    private func send(
        _ request: SecureHTTPRequest, adapter: any NativeAIAdapter, retryWith credential: NativeAIStoredKey? = nil,
        renewedPlanRequest: (@Sendable (String) throws -> SecureHTTPRequest)? = nil,
        received: (@Sendable (Data) -> Void)? = nil
    ) async throws -> SecureHTTPResponse {
        let response = try await transmit(request, received: received)
        guard !(200..<300).contains(response.status) else { return response }
        let failure = adapter.failure(status: response.status, body: OpenAIResponsesAdapter.object(response.data))
        guard let credential, failure.isTransient, let wait = Self.retryWait(response.headers["retry-after"]) else {
            throw failure
        }
        do { try await sleep(wait) } catch is CancellationError { throw NativeAIFailure.cancelledBeforeSend }
        let active = try await storedKey(adapter.provider, matching: credential.handle)
        let retryRequest: SecureHTTPRequest
        if active.secret == credential.secret {
            retryRequest = request
        } else {
            guard adapter.provider == .chatGPTPlan, let renewedPlanRequest else { throw NativeAIFailure.missingKey }
            retryRequest = try renewedPlanRequest(active.secret)
        }
        let second = try await transmit(retryRequest, received: received)
        guard (200..<300).contains(second.status) else {
            throw adapter.failure(status: second.status, body: OpenAIResponsesAdapter.object(second.data))
        }
        return second
    }

    private func transmit(
        _ request: SecureHTTPRequest, received: (@Sendable (Data) -> Void)? = nil
    ) async throws -> SecureHTTPResponse {
        guard !Task.isCancelled else { throw NativeAIFailure.cancelledBeforeSend }
        do {
            if let received { return try await transport.send(request, received: received) }
            return try await transport.send(request)
        } catch is CancellationError {
            throw NativeAIFailure.cancelled
        } catch let error as SecureHTTPError {
            switch error {
            case .timedOut: throw NativeAIFailure.timedOut
            case .offline: throw NativeAIFailure.offline
            case .transport: throw NativeAIFailure.connectionLost
            case .invalidRequest: throw NativeAIFailure.requestRejected
            case .responseTooLarge, .invalidResponse: throw NativeAIFailure.invalidOutput
            }
        }
    }

}

extension NativeAIClient {
    static func retryWait(_ header: String?) -> Duration? {
        guard let header else { return .seconds(1) }
        guard let seconds = Int(header.trimmingCharacters(in: .whitespaces)), seconds >= 0 else { return nil }
        let wait = Duration.seconds(seconds)
        return wait <= longestRetryWait ? wait : nil
    }
}
