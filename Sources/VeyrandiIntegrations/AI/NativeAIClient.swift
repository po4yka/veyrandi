public import Foundation
public import VeyrandiApplication

/// Sends structured requests to the person's own provider account. It never switches provider, model, or key,
/// and it retries once only after a short rate limit or an overloaded server.
public actor NativeAIClient: NativeAIService {
    /// The longest retry hint that the client waits for. A longer wait is reported to the person instead.
    static let longestRetryWait: Duration = .seconds(10)
    static let catalogPageLimit = 10

    private let transport: any SecureHTTPTransport
    private let keys: any NativeAIKeyStore
    private let sleep: @Sendable (Duration) async throws -> Void

    public init(transport: any SecureHTTPTransport, keys: any NativeAIKeyStore) {
        self.init(transport: transport, keys: keys) { try await Task.sleep(for: $0) }
    }

    init(
        transport: any SecureHTTPTransport, keys: any NativeAIKeyStore,
        sleep: @escaping @Sendable (Duration) async throws -> Void
    ) {
        self.transport = transport; self.keys = keys; self.sleep = sleep
    }

    /// The transport of the shipping app: an ephemeral session with one minute for a model to answer.
    public static func live(keys: any NativeAIKeyStore = NativeAIKeychain()) throws -> NativeAIClient {
        NativeAIClient(
            transport: SecureURLSessionTransport(limits: try SecureTransportLimits(timeout: 60)), keys: keys)
    }

    static func adapter(_ provider: NativeAIProvider, model: String? = nil) -> any NativeAIAdapter {
        switch provider {
        case .openAI: OpenAIResponsesAdapter()
        case .anthropic: AnthropicMessagesAdapter()
        case .openRouter: OpenRouterChatAdapter(requested: model)
        }
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse {
        let adapter = Self.adapter(provider, model: request.model)
        let key = try await storedKey(provider)
        let http = try adapter.generation(request, key: key)
        return try await adapter.parseGeneration(send(http, adapter: adapter, retry: true))
    }

    /// Streams the same generation. `partial` gets the answer text after each event; the final response is read
    /// from the whole stream and passes the same checks as a whole response.
    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async throws -> NativeAIStructuredResponse {
        let adapter = Self.adapter(provider, model: request.model)
        let key = try await storedKey(provider)
        let http = try adapter.streamGeneration(request, key: key)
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
            response = try await send(http, adapter: adapter, retry: true) { feed.yield($0) }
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
        let key = try await storedKey(provider)
        guard let http = try adapter.countRequest(request, key: key) else { return nil }
        return try adapter.parseCount(await send(http, adapter: adapter, retry: true))
    }

    public func connect(key: String, provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard NativeAIKeychain.isWellFormed(key) else { throw NativeAIFailure.keyRejected }
        let adapter = Self.adapter(provider)
        let facts = try adapter.parseAccount(
            await send(adapter.accountRequest(key: key), adapter: adapter, retry: false), key: key)
        // The previous key stays until the new key passes its check.
        try await keys.save(key, for: provider)
        return facts
    }

    public func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts {
        let adapter = Self.adapter(provider)
        let key = try await storedKey(provider)
        return try adapter.parseAccount(
            await send(adapter.accountRequest(key: key), adapter: adapter, retry: false), key: key)
    }

    public func removeKey(_ provider: NativeAIProvider) async throws { try await keys.remove(for: provider) }

    public func catalog(_ provider: NativeAIProvider, at instant: Date) async throws -> NativeAIModelCatalog {
        let adapter = Self.adapter(provider)
        let key = try await storedKey(provider)
        var models: [NativeAIModelDescriptor] = []
        var cursor: String?
        for _ in 0..<Self.catalogPageLimit {
            let page = try adapter.parseCatalog(
                await send(adapter.catalogRequest(key: key, after: cursor), adapter: adapter, retry: true))
            models += page.models
            guard let next = page.next, next != cursor else { break }
            cursor = next
        }
        let unique = Dictionary(models.map { ($0.id, $0) }) { first, _ in first }
        return .init(provider: provider, models: Array(unique.values), fetchedAt: instant)
    }

    public func exchangeOpenRouterCode(_ code: String, verifier: String) async throws -> NativeAIAccountFacts {
        let adapter = OpenRouterChatAdapter()
        let response = try await send(
            adapter.exchangeRequest(code: code, verifier: verifier), adapter: adapter, retry: false, checked: false)
        let key = try adapter.parseExchange(response)
        // The code is single-use and the key is already live, so it is stored before the limit read.
        try await keys.save(key, for: .openRouter)
        let account = try? await send(adapter.accountRequest(key: key), adapter: adapter, retry: false)
        return account.flatMap { try? adapter.parseAccount($0, key: key) }
            ?? .init(suffix: OpenRouterChatAdapter.suffix(key))
    }

    private func storedKey(_ provider: NativeAIProvider) async throws -> String {
        let stored: String?
        do { stored = try await keys.key(for: provider) } catch let error as NativeAIFailure { throw error } catch {
            throw NativeAIFailure.keyStoreUnavailable
        }
        guard let stored else { throw NativeAIFailure.missingKey }
        return stored
    }

    /// Sends a request. A transient failure with a short retry hint, or none, is sent once more.
    private func send(
        _ request: SecureHTTPRequest, adapter: any NativeAIAdapter, retry: Bool, checked: Bool = true,
        received: (@Sendable (Data) -> Void)? = nil
    ) async throws -> SecureHTTPResponse {
        let response = try await transmit(request, received: received)
        guard checked, !(200..<300).contains(response.status) else { return response }
        let failure = adapter.failure(status: response.status, body: OpenAIResponsesAdapter.object(response.data))
        guard retry, failure.isTransient, let wait = Self.retryWait(response.headers["retry-after"]) else {
            throw failure
        }
        do { try await sleep(wait) } catch { throw NativeAIFailure.cancelled }
        // The second answer gets the same status check: a streamed error body has no events to show the failure.
        let second = try await transmit(request, received: received)
        guard (200..<300).contains(second.status) else {
            throw adapter.failure(status: second.status, body: OpenAIResponsesAdapter.object(second.data))
        }
        return second
    }

    private func transmit(
        _ request: SecureHTTPRequest, received: (@Sendable (Data) -> Void)? = nil
    ) async throws -> SecureHTTPResponse {
        do {
            try Task.checkCancellation()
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

    /// The wait before one retry: the hint in seconds when it is short, one second without a hint, or nil.
    static func retryWait(_ header: String?) -> Duration? {
        guard let header else { return .seconds(1) }
        guard let seconds = Int(header.trimmingCharacters(in: .whitespaces)), seconds >= 0 else { return nil }
        let wait = Duration.seconds(seconds)
        return wait <= longestRetryWait ? wait : nil
    }
}
