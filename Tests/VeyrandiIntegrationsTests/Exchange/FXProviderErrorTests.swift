import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// Error bodies that a provider sends with a 200 status.
struct FXProviderErrorTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let body: String
        let expected: FXError
        var testDescription: String { "\(body) -> \(expected)" }
    }

    static let cases: [Case] = [
        Case(body: #"{"result":"error","error-type":"invalid-key"}"#, expected: .unauthorized),
        Case(body: #"{"success":false,"error":{"code":101,"type":"missing_access_key"}}"#, expected: .unauthorized),
        Case(body: #"{"success":false,"error":{"code":102,"type":"user_account_inactive"}}"#, expected: .unauthorized),
        Case(body: #"{"error":true,"status":401,"message":"invalid_app_id"}"#, expected: .unauthorized),
        Case(body: #"{"result":"error","error-type":"quota-reached"}"#, expected: .quotaExceeded),
        Case(body: #"{"success":false,"error":{"code":104,"type":"usage_limit_reached"}}"#, expected: .quotaExceeded),
        Case(body: #"{"error":true,"status":429,"message":"not_allowed"}"#, expected: .quotaExceeded),
        Case(body: #"{"result":"error","error-type":"unsupported-code"}"#, expected: .unsupported),
        Case(body: #"{"success":false}"#, expected: .invalidResponse),
        Case(body: #"{"result":"error","error-type":"something-new"}"#, expected: .invalidResponse),
        Case(body: #"{"success":false,"error":{"code":999,"type":"something_new"}}"#, expected: .invalidResponse),
        Case(body: #"{"result":"error","error-type":"inactive-account"}"#, expected: .unauthorized),
        Case(body: #"{"result":"error","error-type":"plan-upgrade-required"}"#, expected: .unsupported),
        Case(body: #"{"result":"error","error-type":"no-data-available"}"#, expected: .unavailable),
    ]

    @Test(arguments: cases) func errorBodyMapsToATypedError(_ item: Case) async throws {
        let client = try fxClient(.exchangeRatePaid, transport: FXFixtureTransport(item.body))
        await #expect(throws: item.expected) { try await client.fetch(FXQuery(source: .exchangeRatePaid)) }
    }
}
