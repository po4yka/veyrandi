import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

struct FXRequestShapeTests {
    private func recordedRequest(_ source: FXSource) async throws -> FXHTTPRequest {
        let recorder = FXRequestRecorder(fixture: FXProviderTests.payload(source))
        let client = FXProviderClient(
            source: source,
            dependencies: FXDependencies(
                transport: recorder, credentials: FXFixtureCredential(),
                now: { Date(timeIntervalSince1970: 1_791_072_000) }),
            options: try FXProviderOptions())
        _ = try await client.fetch(FXQuery(source: source))
        return try #require(await recorder.recorded().first)
    }

    @Test(arguments: [FXSource.exchangeRatePaid, .exchangeRateHost, .currencyAPI, .openExchangeRates])
    func keyedRequestPrintsOnlyTheHost(_ source: FXSource) async throws {
        let request = try await recordedRequest(source)
        var dumped = ""
        dump(request, to: &dumped)
        let texts = [
            dumped, String(reflecting: request), "\(request)", String(describing: request),
            String(describing: Mirror(reflecting: request).children),
        ]
        for text in texts {
            #expect(!text.contains("synthetic-token"))
            #expect(!text.contains("https://"))
            #expect(!text.contains("/v6/") && !text.contains("access_key"))
        }
        #expect(String(reflecting: request).contains(try #require(request.url.host)))
    }
}
