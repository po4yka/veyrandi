import Foundation
import Synchronization
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

struct ChatGPTPlanTests {
    private let adapter = OpenAIResponsesAdapter(provider: .chatGPTPlan)

    @Test func planRequestSendsTheReviewedSchemaAndOnlySupportedFields() throws {
        let request = NativeAIStructuredRequest(
            model: "visible-model", instructions: "Use the facts.", input: "Reviewed facts",
            schemaName: "answer", schema: .object([.init("text", .string)]))
        let http = try adapter.generation(request, key: "test-token")
        let data = try #require(http.body)
        let body = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(http.url.absoluteString == "https://api.openai.com/v1/responses")
        #expect(body["stream"] as? Bool == true)
        #expect(body["store"] as? Bool == false)
        #expect(body["max_output_tokens"] == nil)
        #expect(body["input"] as? [[String: String]] == [["role": "user", "content": "Reviewed facts"]])
        let format = try #require((body["text"] as? [String: Any])?["format"] as? [String: Any])
        #expect(format["strict"] as? Bool == true)
        #expect(format["name"] as? String == "answer")
    }

    @Test func accountCatalogAndLateQuotaFailureUsePlanContracts() throws {
        let models = [
            ["slug": "visible", "display_name": "Visible", "visibility": "list"],
            ["slug": "hidden", "display_name": "Hidden", "visibility": "hide"],
        ]
        let data = try JSONSerialization.data(withJSONObject: ["models": models])
        let catalog = try adapter.parseCatalog(.init(status: 200, data: data, headers: [:]))
        #expect(catalog.models.map(\.id) == ["visible"])
        let failed =
            ["status": "failed", "error": ["code": "subscription_sharing_usage_limit_exceeded"]] as [String: Any]
        let body = try adapter.streamResponse([["type": "response.failed", "response": failed]], text: "partial")
        #expect(throws: NativeAIFailure.spendLimit) { try adapter.parseGeneration(body: body, headers: [:]) }
        #expect(throws: NativeAIFailure.truncated) { try adapter.streamResponse([], text: "partial") }
    }

    @Test func callbackIgnoresOtherStatesAndAcceptsOnlyItsOwnAttempt() async throws {
        let server = try ChatGPTLoopback()
        let callback = try await server.receive(state: "expected") { redirect in
            let session = URLSession(configuration: .ephemeral)
            defer { session.finishTasksAndInvalidate() }
            let wrong = redirect.appending(queryItems: [.init(name: "state", value: "other")])
            let right = redirect.appending(queryItems: [.init(name: "state", value: "expected")])
            do {
                let (_, rejected) = try await session.data(from: wrong)
                #expect((rejected as? HTTPURLResponse)?.statusCode == 400)
                _ = try await session.data(from: right)
            } catch { Issue.record("Loopback request failed") }
        }
        #expect(callback.host == "127.0.0.1")
        #expect(callback.path == "/auth/callback")
        #expect(callback.query == "state=expected")
    }

    private final class SessionStorage: ChatGPTPlanStorage {
        private let records = Mutex<[String: Data]>([:])
        func read(_ name: String) -> Data? { records.withLock { $0[name] } }
        func save(_ data: Data, as name: String) { records.withLock { $0[name] = data } }
    }

    @Test(arguments: [false, true])
    func catalogRetriesWithARenewedTokenOnlyForTheReviewedSession(switchAccount: Bool) async throws {
        let storage = SessionStorage()
        let record = ChatGPTPlanRecord(
            handle: UUID(), client: "synthetic-client", subject: "example", label: "Example",
            access: "initial-value", refresh: "first", idToken: "example-id",
            scopes: ["chatgpt.tokens.use.direct"], expiry: .distantFuture)
        storage.save(try JSONEncoder().encode(record), as: "session")
        let network = FXScriptedTransport { request in
            if request.url.lastPathComponent == "token" {
                let reply = #"{"token_type":"Bearer","access_token":"renewed","expires_in":3600}"#
                return .init(status: 200, data: Data(reply.utf8))
            }
            if request.headers["Authorization"] == "Bearer renewed" {
                return .init(status: 200, data: Data(#"{"models":[]}"#.utf8))
            }
            return .init(status: 503, data: Data())
        }
        let session = ChatGPTPlanSession(transport: network, vault: storage)
        let client = NativeAIClient(transport: network, keys: NativeAIMemoryKeys(), plan: session) { _ in
            var expired = record
            expired.expiry = .distantPast
            if switchAccount { expired.handle = UUID() }
            storage.save(try JSONEncoder().encode(expired), as: "session")
        }
        if switchAccount {
            await #expect(throws: NativeAIFailure.routeChanged) {
                try await client.catalog(.chatGPTPlan, handle: record.handle, at: Date())
            }
            #expect(await network.recorded().map(\.url.lastPathComponent) == ["models"])
        } else {
            let catalog = try await client.catalog(.chatGPTPlan, handle: record.handle, at: Date())
            #expect(catalog.credentialHandle == record.handle)
            let requests = await network.recorded()
            #expect(requests.map(\.url.lastPathComponent) == ["models", "token", "models"])
            #expect(requests.compactMap { $0.headers["Authorization"] } == ["Bearer initial-value", "Bearer renewed"])
        }
    }

    @Test func restoredPlanUsesTheReviewedAccountFromModelSelectionThroughCompletion() async throws {
        let storage = SessionStorage()
        let record = ChatGPTPlanRecord(
            handle: UUID(), client: "synthetic-client", subject: "example", label: "Example",
            access: "plan-session", refresh: "", idToken: "example-id",
            scopes: ["chatgpt.tokens.use.direct"], expiry: .distantFuture)
        storage.save(try JSONEncoder().encode(record), as: "session")
        let reply = #"{"text":"Reviewed facts."}"#
        let message = ["type": "message", "content": [["type": "output_text", "text": reply]]] as [String: Any]
        let event =
            ["type": "response.completed", "response": ["status": "completed", "output": [message]]] as [String: Any]
        let completed = try JSONSerialization.data(withJSONObject: event)
        let network = FXScriptedTransport { request in
            #expect(request.headers["Authorization"] == "Bearer plan-session")
            if request.url.path == "/v1/models" {
                let catalog = """
                    {"models":[{"slug":"visible","display_name":"Visible","visibility":"list"},
                    {"slug":"another","display_name":"Another","visibility":"list"}]}
                    """
                return .init(status: 200, data: Data(catalog.utf8), headers: [:])
            }
            #expect(request.url.path == "/v1/responses")
            let stream = Data("data: ".utf8) + completed + Data("\n\n".utf8)
            return .init(status: 200, data: stream, headers: ["content-type": "text/event-stream"])
        }
        let session = ChatGPTPlanSession(transport: network, vault: storage)
        let client = NativeAIClient(transport: network, keys: NativeAIMemoryKeys(), plan: session) { _ in }
        let catalog = try await client.catalog(.chatGPTPlan, handle: record.handle, at: Date())
        #expect(catalog.credentialHandle == record.handle)
        #expect(catalog.models.map(\.id) == ["visible", "another"])
        let model = try #require(catalog.models.first)
        let request = NativeAIStructuredRequest(
            model: model.id, instructions: "Use the facts.", input: "Reviewed facts",
            schemaName: "answer", schema: .object([.init("text", .string)]), credentialHandle: record.handle)
        let answer = try await client.generate(request, provider: .chatGPTPlan)
        #expect(answer.json == Data(reply.utf8))
        _ = try await session.disconnect()
        await #expect(throws: NativeAIFailure.permissionDenied) {
            try await client.generate(request, provider: .chatGPTPlan)
        }
        #expect(await network.recorded().count == 2)
    }

    @Test func concurrentRenewalUsesOneGrantAndDisconnectRevokesItsReplacement() async throws {
        let storage = SessionStorage()
        let record = ChatGPTPlanRecord(
            handle: UUID(), client: "synthetic-client", subject: "synthetic",
            label: "Example", access: "expired", refresh: "first", idToken: "example-id",
            scopes: ["chatgpt.tokens.use.direct"], expiry: .distantPast)
        storage.save(try JSONEncoder().encode(record), as: "session")
        let network = FXScriptedTransport { request in
            let reply =
                request.url.lastPathComponent == "token"
                ? #"{"token_type":"Bearer","access_token":"renewed","refresh_token":"second","expires_in":3600}"# : ""
            return .init(status: 200, data: Data(reply.utf8), headers: [:])
        }
        let session = ChatGPTPlanSession(transport: network, vault: storage)
        await #expect(throws: NativeAIFailure.routeChanged) { try await session.token(expected: UUID()) }
        async let first = session.token(expected: record.handle)
        async let second = session.token(expected: record.handle)
        let results = try await [first, second]
        #expect(results.map { $0.handle } == [record.handle, record.handle])
        #expect(results.map { $0.secret } == ["renewed", "renewed"])
        #expect(try await session.disconnect())
        #expect(try await session.account() == nil)
        let requests = await network.recorded()
        #expect(requests.map(\.url.lastPathComponent) == ["token", "revoke"])
        let form = String(data: requests.last?.body ?? Data(), encoding: .utf8)
        #expect(form?.contains("token=second") == true)
        await #expect(throws: NativeAIFailure.permissionDenied) { try await session.token(expected: record.handle) }
    }

    @Test func connectingAfterDisconnectLetsThePersonChooseAnyAccount() async throws {
        let storage = SessionStorage()
        let record = ChatGPTPlanRecord(
            handle: UUID(), client: "synthetic-client", subject: "synthetic",
            label: "Example", access: "valid", refresh: "", idToken: "example-id",
            scopes: ["chatgpt.tokens.use.direct"], expiry: .distantFuture)
        storage.save(try JSONEncoder().encode(record), as: "session")
        let network = FXScriptedTransport { _ in .init(status: 200, data: Data(), headers: [:]) }
        let session = ChatGPTPlanSession(transport: network, vault: storage)
        #expect(try await session.disconnect() == false)
        let (pages, page) = AsyncStream<URL>.makeStream()
        let attempt = Task { try await session.authorize(switchAccount: false) { page.yield($0) } }
        var opened: URL?
        for await url in pages {
            opened = url
            break
        }
        attempt.cancel()
        _ = await attempt.result
        let items = URLComponents(url: try #require(opened), resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(items.first { $0.name == "client_id" }?.value == "dynamic_agent_client")
        #expect(items.contains { $0.name == "agent_name_hint" })
        #expect(!items.contains { $0.name == "id_token_hint" })
    }

    @Test func pkceMatchesThePublishedS256TestVector() {
        #expect(
            ChatGPTPlanIdentity.challenge("dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
                == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    @Test func signedIdentityBindsTheAccountToTheAuthorizedClientAndAttempt() throws {
        let modulus =
            "5XHYwJA3QqchEzjuBcfBk6FMREeIh0K5G0fri2RiSz52ZmS9xmfflTxqy8Lp5OutUwWuDjgI"
            + "BoVjQ_5bWwtC1pvF1oeqzHPuXnMwWVHdkrui-6OA2IkX585OKGlZJ0Yaqd10bh9lXKQS-XHh"
            + "9Eo1T1kQtcmo4Ub77y1-pouSQ0qqT8B9gm2yYSC57m8tAyKUwze737Mhnp8Kh4Np1w8ZMByY"
            + "ZLXSn4c0I-wmRKZDrU9rir7Ygejsd_LbFdq0hI_FgnrSq4VNPnPbKf_nuvJxq3Y6bQkV2eN4"
            + "OY6f5mvw7su5jzq34_P4Qk8imzPjzBsouCoub1EywHVlPez1SmHZYQ"
        let header = "eyJhbGciOiJSUzI1NiIsImtpZCI6InN5bnRoZXRpYyJ9"
        let payload =
            "eyJpc3MiOiJodHRwczovL2F1dGgub3BlbmFpLmNvbSIsInN1YiI6ImV4YW1wbGUiLCJhdWQi"
            + "OiJ0ZXN0LWNsaWVudCIsIm5vbmNlIjoiZXhwZWN0ZWQiLCJleHAiOjE5MDAwMDAwMDB9"
        let signature =
            "kVbqYRiD4v1SpvFlmHh_rh2qfB0hGw1gPaR_ZOwUIY5C5Vhh_6qgQPh4MNVjN69bMOfpPXAN"
            + "dyzEOvcMignacKQDGlVZ_rXT_3uuW-jlhlSiDQa5Guw89INK-RFmOzK87vduu6jwhBRY3sof"
            + "fgmZ3Uyou95-xHbwK-mjS3MtCwF-jrCohE2SPwiCVvMVIh5k-IKvpI0gJBxs_7VOT5WTEBeg"
            + "z4XqKkppDgGkaDwnV4On9XQLU0clbQwOJ6TdxrIhcp6aPhymLL9_aDiS_kDlihNJ6KR5Jz8I"
            + "K2gE2FmlWBITWMNokxlm_gecJ0O-wi_eTZ5EHsbW5yxsIoFCJ1dzrA"
        let token = [header, payload, signature].joined(separator: ".")
        let keys = try JSONSerialization.data(withJSONObject: [
            "keys": [["kty": "RSA", "kid": "synthetic", "n": modulus, "e": "AQAB"]]
        ])
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let identity = try ChatGPTPlanIdentity.verify(
            token, client: "test-client", nonce: "expected", keys: keys, now: now)
        #expect(identity.sub == "example")
        #expect(throws: NativeAIFailure.signInFailed) {
            try ChatGPTPlanIdentity.verify(token, client: "other", nonce: "expected", keys: keys, now: now)
        }
        #expect(throws: NativeAIFailure.signInFailed) {
            try ChatGPTPlanIdentity.verify(token, client: "test-client", nonce: "stale", keys: keys, now: now)
        }
        #expect(throws: NativeAIFailure.signInFailed) {
            try ChatGPTPlanIdentity.verify(
                [header, payload, "AAAA"].joined(separator: "."), client: "test-client",
                nonce: "expected", keys: keys, now: now)
        }
    }
}
