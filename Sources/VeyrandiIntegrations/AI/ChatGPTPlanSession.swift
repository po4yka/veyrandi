public import Foundation
public import VeyrandiApplication

actor ChatGPTPlanSession {
    private let transport: any SecureHTTPTransport
    private let vault: any ChatGPTPlanStorage
    private var refreshTask: Task<Void, Never>?
    private var refreshWaiters: [UUID: CheckedContinuation<ChatGPTPlanRecord, any Error>] = [:]
    private var pending: UUID?
    private static let issuer = "https://auth.openai.com"
    private static let resource = "https://api.openai.com/v1"
    private static let scope = "openid profile email offline_access resource.invoke chatgpt.tokens.use.direct"

    init(transport: any SecureHTTPTransport, vault: any ChatGPTPlanStorage = ChatGPTPlanVault()) {
        self.transport = transport
        self.vault = vault
    }

    private func record() throws -> ChatGPTPlanRecord? {
        guard let data = try vault.read("session") else { return nil }
        do {
            return try JSONDecoder().decode(ChatGPTPlanRecord.self, from: data)
        } catch {
            throw NativeAIFailure.keyStoreUnavailable
        }
    }

    func account() throws -> ChatGPTPlanAccount? {
        guard let saved = try record(), !saved.idToken.isEmpty else { return nil }
        return saved.account
    }

    private func hostID() throws -> String {
        if let data = try vault.read("host"), let host = String(data: data, encoding: .utf8) { return host }
        let host = "urn:uuid:" + UUID().uuidString.lowercased()
        try vault.save(Data(host.utf8), as: "host")
        return host
    }

    func authorize(
        switchAccount: Bool, now: @escaping @Sendable () -> Date, open: @escaping @MainActor @Sendable (URL) -> Void
    ) async throws -> ChatGPTPlanAccount {
        let attempt = UUID()
        pending = attempt
        defer { if pending == attempt { pending = nil } }
        let state = ChatGPTPlanIdentity.random()
        let nonce = ChatGPTPlanIdentity.random()
        let verifier = ChatGPTPlanIdentity.random()
        let saved = switchAccount ? nil : try record().flatMap { $0.idToken.isEmpty ? nil : $0 }
        let host = try hostID()
        let loopback = try ChatGPTLoopback()
        let callback = try await loopback.receive(state: state) { redirect in
            var form = [
                "response_type": "code", "client_id": saved?.client ?? "dynamic_agent_client",
                "ext_agent_host_id": host, "scope": Self.scope, "resource": Self.resource,
                "state": state, "nonce": nonce, "code_challenge_method": "S256",
                "code_challenge": ChatGPTPlanIdentity.challenge(verifier), "redirect_uri": redirect.absoluteString,
            ]
            if let saved {
                if !saved.idToken.isEmpty { form["id_token_hint"] = saved.idToken }
                if !saved.idToken.isEmpty && !saved.account.permitsUsage { form["prompt"] = "consent" }
            } else {
                form["agent_name_hint"] = "Veyrandi"
            }
            var url = URLComponents()
            url.scheme = "https"; url.host = "auth.openai.com"; url.path = "/api/accounts/authorize"
            url.queryItems = form.map { URLQueryItem(name: $0.key, value: $0.value) }
            if let url = url.url { await open(url) }
        }
        return try await finish(
            callback, attempt: attempt, saved: saved, pkce: (nonce: nonce, verifier: verifier), now: now)
    }

    private func finish(
        _ callback: URL, attempt: UUID, saved: ChatGPTPlanRecord?, pkce: (nonce: String, verifier: String),
        now: @Sendable () -> Date
    ) async throws -> ChatGPTPlanAccount {
        try Task.checkCancellation()
        guard var redirect = URLComponents(url: callback, resolvingAgainstBaseURL: false),
            let items = redirect.queryItems, Set(items.map(\.name)).count == items.count,
            !items.contains(where: { $0.name == "error" }),
            let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty
        else {
            throw NativeAIFailure.signInFailed
        }
        let returned = items.first(where: { $0.name == "client_id" })?.value
        guard let client = returned ?? saved?.client, !client.isEmpty, client != "dynamic_agent_client",
            saved == nil || client == saved?.client
        else { throw NativeAIFailure.signInFailed }
        redirect.query = nil
        guard let uri = redirect.url else { throw NativeAIFailure.signInFailed }
        let reply = try await tokens([
            "grant_type": "authorization_code", "client_id": client,
            "code": code, "redirect_uri": uri.absoluteString, "code_verifier": pkce.verifier,
        ])
        guard let id = reply.idToken, let scopes = reply.scope
        else { throw NativeAIFailure.signInFailed }
        guard let keysURL = URL(string: Self.issuer + "/.well-known/jwks.json") else {
            throw NativeAIFailure.signInFailed
        }
        let jwks = try await send(.init(url: keysURL))
        guard jwks.status == 200 else { throw NativeAIFailure.signInFailed }
        let claims = try ChatGPTPlanIdentity.verify(id, client: client, nonce: pkce.nonce, keys: jwks.data, now: now())
        guard saved == nil || saved?.subject == claims.sub, attempt == pending else {
            throw NativeAIFailure.routeChanged
        }
        try Task.checkCancellation()
        let value = ChatGPTPlanRecord(
            handle: UUID(), client: client, subject: claims.sub,
            label: claims.email ?? "ChatGPT", access: reply.accessToken,
            refresh: reply.refreshToken ?? "", idToken: id, scopes: scopes.components(separatedBy: " "),
            expiry: now().addingTimeInterval(reply.expiresIn))
        try vault.save(try JSONEncoder().encode(value), as: "session")
        return value.account
    }

    func token(expected: UUID?, now: @escaping @Sendable () -> Date) async throws -> NativeAIStoredKey {
        guard let current = try record(), current.account.permitsUsage else { throw NativeAIFailure.permissionDenied }
        guard expected == nil || expected == current.handle else { throw NativeAIFailure.routeChanged }
        if current.expiry.timeIntervalSince(now()) > 90 { return (current.handle, current.access) }
        let renewed = try await refreshed { try await self.renew(current, now: now) }
        guard try record()?.handle == current.handle, renewed.handle == current.handle,
            renewed.account.permitsUsage
        else { throw NativeAIFailure.routeChanged }
        return (renewed.handle, renewed.access)
    }

    private func renew(_ current: ChatGPTPlanRecord, now: @Sendable () -> Date) async throws -> ChatGPTPlanRecord {
        guard !current.refresh.isEmpty else { throw NativeAIFailure.keyRejected }
        let reply: TokenReply
        do {
            reply = try await tokens([
                "grant_type": "refresh_token", "refresh_token": current.refresh, "client_id": current.client,
            ])
        } catch NativeAIFailure.keyRejected {
            if try record()?.handle == current.handle { try clearTokens(current) }
            throw NativeAIFailure.keyRejected
        }
        try Task.checkCancellation()
        guard try record()?.handle == current.handle else { throw NativeAIFailure.routeChanged }
        var value = current
        value.access = reply.accessToken; value.refresh = reply.refreshToken ?? current.refresh
        value.expiry = now().addingTimeInterval(reply.expiresIn)
        if let scopes = reply.scope { value.scopes = scopes.components(separatedBy: " ") }
        try vault.save(try JSONEncoder().encode(value), as: "session")
        return value
    }

    func disconnect() async throws -> Bool {
        pending = nil
        if refreshTask != nil {
            do {
                _ = try await refreshed()
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                NativeFailureLog.record("chatgpt plan refresh before disconnect", error)
            }
        }
        guard let value = try record() else { return true }
        try clearTokens(value)
        guard !value.refresh.isEmpty else { return false }
        let form = ["client_id": value.client, "token": value.refresh, "token_type_hint": "refresh_token"]
        do {
            return try await post("revoke", form).status == 200
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            NativeFailureLog.record("chatgpt plan revoke", error)
            return false
        }
    }

    private func clearTokens(_ record: ChatGPTPlanRecord) throws {
        var saved = record
        saved.access = ""; saved.refresh = ""; saved.idToken = ""; saved.scopes = []
        try vault.save(try JSONEncoder().encode(saved), as: "session")
    }
}

extension ChatGPTPlanSession {
    private func refreshed(starting: (@Sendable () async throws -> ChatGPTPlanRecord)? = nil) async throws
        -> ChatGPTPlanRecord
    {
        let id = UUID()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                guard !Task.isCancelled else {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                if refreshTask == nil {
                    guard let starting else {
                        continuation.resume(
                            with: Result {
                                guard let value = try record() else { throw NativeAIFailure.keyRejected }
                                return value
                            })
                        return
                    }
                    refreshTask = Task {
                        let result: Result<ChatGPTPlanRecord, any Error>
                        do { result = .success(try await starting()) } catch { result = .failure(error) }
                        refreshTask = nil
                        let waiters = refreshWaiters
                        refreshWaiters.removeAll()
                        for waiter in waiters.values { waiter.resume(with: result) }
                    }
                }
                refreshWaiters[id] = continuation
            }
        } onCancel: {
            Task { await self.cancelRefreshWaiter(id) }
        }
    }

    private func cancelRefreshWaiter(_ id: UUID) {
        refreshWaiters.removeValue(forKey: id)?.resume(throwing: CancellationError())
    }

    private struct TokenReply: Decodable {
        let tokenType: String
        let accessToken: String
        let refreshToken: String?
        let idToken: String?
        let expiresIn: Double
        let scope: String?
    }

    private func tokens(_ form: [String: String]) async throws -> TokenReply {
        let response = try await post("token", form.merging(["resource": Self.resource]) { _, rhs in rhs })
        guard response.status == 200 else {
            let body = NativeAIJSON.object(response.data)
            let code = body?["error"] as? String ?? (body?["error"] as? [String: Any])?["code"] as? String
            let expired = [
                "invalid_grant", "invalid_refresh_token", "token_expired", "refresh_token_expired",
                "refresh_token_invalidated", "refresh_token_reused",
            ]
            if let code, expired.contains(code) { throw NativeAIFailure.keyRejected }
            throw NativeAIFailure.signInFailed
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let reply: TokenReply
        do {
            reply = try decoder.decode(TokenReply.self, from: response.data)
        } catch {
            throw NativeAIFailure.signInFailed
        }
        guard reply.tokenType.lowercased() == "bearer", !reply.accessToken.isEmpty, reply.expiresIn > 0
        else { throw NativeAIFailure.signInFailed }
        return reply
    }

    private func post(_ endpoint: String, _ form: [String: String]) async throws -> SecureHTTPResponse {
        var components = URLComponents()
        components.queryItems = form.map { URLQueryItem(name: $0.key, value: $0.value) }
        let body = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let body, let url = URL(string: Self.issuer + "/api/accounts/oauth/" + endpoint) else {
            throw NativeAIFailure.signInFailed
        }
        return try await send(
            .init(
                method: .post, url: url, headers: ["Content-Type": "application/x-www-form-urlencoded"],
                body: Data(body.utf8)))
    }
}

extension ChatGPTPlanSession {
    private func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse {
        do {
            return try await transport.send(request)
        } catch let error as SecureHTTPError {
            switch error {
            case .offline: throw NativeAIFailure.offline
            case .timedOut: throw NativeAIFailure.timedOut
            case .transport: throw NativeAIFailure.connectionLost
            case .invalidRequest, .invalidResponse, .responseTooLarge: throw NativeAIFailure.signInFailed
            }
        }
    }
}

extension NativeAIClient: ChatGPTPlanConnecting {
    public func authorize(switchAccount: Bool, open: @escaping @MainActor @Sendable (URL) -> Void) async throws
        -> ChatGPTPlanAccount
    {
        try await plan.authorize(switchAccount: switchAccount, now: now, open: open)
    }

    public func account() async throws -> ChatGPTPlanAccount? { try await plan.account() }
    public func disconnect() async throws -> Bool { try await plan.disconnect() }
}
