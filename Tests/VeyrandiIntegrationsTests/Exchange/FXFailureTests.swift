import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

struct FXFailedTransport: SecureHTTPTransport {
    func send(_ request: SecureHTTPRequest) throws -> SecureHTTPResponse {
        throw NSError(domain: "SyntheticTransportDetails", code: 1)
    }
}

struct FXFailedCredential: FXCredentialStore {
    func credential(for source: FXSource) throws -> String? {
        throw NSError(domain: "SyntheticCredentialDetails", code: 1)
    }
}

struct FXFailureTests {
    @Test func foreignTransportErrorIsSanitized() async throws {
        let client = FXProviderClient(
            source: .nbg, dependencies: FXDependencies(transport: FXFailedTransport(), now: Date.init),
            options: try FXProviderOptions())
        await #expect(throws: FXError.transport) { try await client.fetch(FXQuery(source: .nbg)) }
    }

    @Test func foreignCredentialErrorIsSanitized() async throws {
        let client = FXProviderClient(
            source: .currencyAPI,
            dependencies: FXDependencies(
                transport: FXFailedTransport(), credentials: FXFailedCredential(), now: Date.init),
            options: try FXProviderOptions())
        await #expect(throws: FXError.credentialStoreUnavailable) {
            try await client.fetch(FXQuery(source: .currencyAPI))
        }
    }

    @Test func treasuryInvalidDecimalIsTyped() async throws {
        let payload = """
            {"data":[{"country_currency_desc":"Euro Zone-Euro","exchange_rate":"bad","record_date":"2026-09-30"}],\
            "meta":{"total-count":1,"total-pages":1}}
            """
        let client = FXProviderClient(
            source: .treasury, dependencies: FXDependencies(transport: FXFixtureTransport(payload), now: Date.init),
            options: try FXProviderOptions())
        await #expect(throws: FXError.invalidResponse) { try await client.fetch(FXQuery(source: .treasury)) }
    }
}
