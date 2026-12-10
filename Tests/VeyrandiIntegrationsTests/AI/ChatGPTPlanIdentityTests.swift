import Foundation
import Security
import Synchronization
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

final class PlanIdentityFixture: Sendable {
    private let signingKey: Mutex<SecKey>
    let keys: Data

    init() throws {
        let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeRSA, kSecAttrKeySizeInBits: 2048]
        let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
        let publicKey = try #require(SecKeyCopyPublicKey(key))
        let der = try #require(SecKeyCopyExternalRepresentation(publicKey, nil)) as Data
        let prefix = Data([0x30, 0x82, 0x01, 0x0A, 0x02, 0x82, 0x01, 0x01, 0x00])
        let exponent = Data([0x01, 0x00, 0x01])
        let trailer = Data([0x02, 0x03]) + exponent
        try #require(der.count == prefix.count + 256 + trailer.count)
        try #require(der.starts(with: prefix) && der.suffix(trailer.count) == trailer)
        let modulus = der.dropFirst(prefix.count).prefix(256)
        keys = try JSONSerialization.data(withJSONObject: [
            "keys": [
                [
                    "kty": "RSA", "kid": "synthetic", "alg": "RS256", "use": "sig",
                    "n": ChatGPTPlanIdentity.encoded(modulus), "e": ChatGPTPlanIdentity.encoded(exponent),
                ]
            ]
        ])
        signingKey = Mutex(key)
    }

    func signed(_ claims: [String: Any]) throws -> String {
        let header = Data(#"{"alg":"RS256","kid":"synthetic"}"#.utf8)
        let payload = try JSONSerialization.data(withJSONObject: claims)
        let message = ChatGPTPlanIdentity.encoded(header) + "." + ChatGPTPlanIdentity.encoded(payload)
        let signature = signingKey.withLock { key in
            SecKeyCreateSignature(key, .rsaSignatureMessagePKCS1v15SHA256, Data(message.utf8) as CFData, nil) as Data?
        }
        return message + "." + ChatGPTPlanIdentity.encoded(try #require(signature))
    }
}

struct ChatGPTPlanIdentityBoundaryTests {
    @Test func signedClaimsMustIdentifyTheIssuerClientAccountAndAttemptBeforeExpiry() throws {
        let signer = try PlanIdentityFixture()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let claims: [String: Any] = [
            "iss": "https://auth.openai.com", "sub": "example", "aud": ["client", "service"], "azp": "client",
            "exp": now.timeIntervalSince1970 + 1, "nonce": "attempt",
        ]
        func verify(_ changes: [String: Any]) throws -> ChatGPTPlanIdentity.Claims {
            let token = try signer.signed(claims.merging(changes) { _, replacement in replacement })
            return try ChatGPTPlanIdentity.verify(
                token, client: "client", nonce: "attempt", keys: signer.keys, now: now)
        }
        let identity = try verify([:])
        #expect(identity.sub == "example")
        for change: [String: Any] in [
            ["iss": "https://issuer.invalid"], ["sub": ""], ["aud": ["service"]],
            ["azp": NSNull()], ["azp": "service"], ["exp": now.timeIntervalSince1970], ["nonce": "other"],
        ] {
            #expect(throws: NativeAIFailure.signInFailed) { try verify(change) }
        }
    }
}

struct ChatGPTPlanStoredCredentialTests {
    private struct ReadOnlyPlanStorage: ChatGPTPlanStorage {
        var session: Data?
        var locked = false

        func read(_ name: String) throws -> Data? {
            if locked { throw NativeAIFailure.keyStoreUnavailable }
            return name == "session" ? session : nil
        }

        func save(_ data: Data, as name: String) throws { throw NativeAIFailure.keyStoreUnavailable }
    }

    @Test func damagedOrInaccessibleSessionPreventsAuthentication() async {
        let network = FXScriptedTransport { _ in .init(status: 500, data: Data()) }
        let corrupt = ChatGPTPlanSession(transport: network, vault: ReadOnlyPlanStorage(session: Data([0xFF])))
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) { try await corrupt.account() }
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) {
            try await corrupt.token(expected: nil, now: Date.init)
        }
        let locked = ChatGPTPlanSession(transport: network, vault: ReadOnlyPlanStorage(locked: true))
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) { try await locked.account() }
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) {
            try await locked.token(expected: nil, now: Date.init)
        }
        #expect(await network.recorded().isEmpty)
    }

    @Test func aFailedLocalDisconnectKeepsTheStoredAccountAndDoesNotRevokeIt() async throws {
        let account = ChatGPTPlanRecord(
            handle: UUID(), client: "test-client", subject: "example", label: "Example",
            access: "synthetic-access", refresh: "synthetic-refresh", idToken: "synthetic-identity",
            scopes: ["chatgpt.tokens.use.direct"], expiry: .distantFuture)
        let storage = ReadOnlyPlanStorage(session: try JSONEncoder().encode(account))
        let network = FXScriptedTransport { _ in .init(status: 500, data: Data()) }
        let session = ChatGPTPlanSession(transport: network, vault: storage)
        await #expect(throws: NativeAIFailure.keyStoreUnavailable) { try await session.disconnect() }
        let stored = try #require(try await session.account())
        #expect(stored.handle == account.handle && stored.label == account.label && stored.permitsUsage)
        let credential = try await session.token(expected: account.handle, now: Date.init)
        #expect(credential.handle == account.handle && credential.secret == account.access)
        #expect(await network.recorded().isEmpty)
    }
}
