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

/// What each source asks for on a dated read. The request is built before the response is decoded, so these tests
/// read the recorded request and do not depend on the response shape.
struct FXDatedRequestTests {
    private func request(_ source: FXSource, on date: FinancialDate) async throws -> FXHTTPRequest {
        let transport = FXScriptedTransport { _ in
            FXHTTPResponse(status: 200, data: Data(FXProviderTests.payload(source).utf8))
        }
        _ = try? await fxClient(source, transport: transport).fetch(FXQuery(source: source, period: .date(date)))
        return try #require(await transport.recorded().first)
    }

    @Test func cbrUsesDateReqInDayMonthYearOrder() async throws {
        let sent = try await request(.cbr, on: fxDay(2026, 10, 1))
        #expect(sent.url.path == "/scripts/XML_daily.asp")
        #expect(sent.parameter("date_req") == "01/10/2026")
    }

    @Test func exchangeRatePaidPutsTheDateInThePath() async throws {
        let sent = try await request(.exchangeRatePaid, on: fxDay(2026, 10, 1))
        #expect(sent.url.path == "/v6/synthetic-token/history/USD/2026/10/1")
        #expect(sent.url.query == nil)
    }

    @Test func openExchangeRatesPutsTheDateInThePath() async throws {
        let sent = try await request(.openExchangeRates, on: fxDay(2026, 10, 1))
        #expect(sent.url.path == "/api/historical/2026-10-01.json")
    }

    @Test(arguments: [
        (FXSource.nbg, "/gw/api/ct/monetarypolicy/currencies/en/json"),
        (.frankfurter, "/v2/rates"),
        (.currencyAPI, "/v3/historical"),
        (.exchangeRateHost, "/historical"),
    ])
    func isoDateParameterSources(_ source: FXSource, _ path: String) async throws {
        let sent = try await request(source, on: fxDay(2026, 10, 1))
        #expect(sent.url.path == path)
        #expect(sent.parameter("date") == "2026-10-01")
    }

    @Test func ecbDatedReadUsesTheHistoryFile() async throws {
        let sent = try await request(.ecb, on: fxDay(2026, 10, 1))
        #expect(sent.url.path == "/stats/eurofxref/eurofxref-hist.xml")
    }

    @Test func federalReserveAndTreasuryDatedReadsBoundTheWindowByTheDate() async throws {
        let fed = try await request(.federalReserve, on: fxDay(2026, 10, 1))
        #expect(fed.parameter("to") == "2026-10-01")
        let treasury = try await request(.treasury, on: fxDay(2026, 10, 1))
        #expect(treasury.parameter("filter") == "record_date:lte:2026-10-01")
    }
}
