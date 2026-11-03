import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

actor FXRequestRecorder: SecureHTTPTransport {
    let fixture: String
    private var requests: [SecureHTTPRequest] = []
    init(fixture: String) { self.fixture = fixture }
    func send(_ request: SecureHTTPRequest) throws -> SecureHTTPResponse {
        requests.append(request)
        return SecureHTTPResponse(status: 200, data: Data(fixture.utf8))
    }
    func recorded() -> [SecureHTTPRequest] { requests }
}

struct FXContractTests {
    private func client(_ source: FXSource, transport: any SecureHTTPTransport) throws -> FXProviderClient {
        FXProviderClient(
            source: source,
            dependencies: FXDependencies(
                transport: transport, credentials: FXFixtureCredential(),
                now: { Date(timeIntervalSince1970: 1_791_072_000) }),
            options: try FXProviderOptions())
    }

    @Test(arguments: FXSource.allCases) func reviewedHostsAndNoAmounts(_ source: FXSource) async throws {
        let recorder = FXRequestRecorder(fixture: FXProviderTests.payload(source))
        _ = try await client(source, transport: recorder).fetch(FXQuery(source: source))
        let request = try #require(await recorder.recorded().first)
        #expect(request.url.scheme == "https")
        #expect(request.url.user == nil)
        let names = Set(URLComponents(url: request.url, resolvingAgainstBaseURL: false)?.queryItems?.map(\.name) ?? [])
        #expect(!names.contains("amount"))
        #expect(!request.description.contains("synthetic-token"))
        if source == .currencyAPI || source == .tbc { #expect(request.headers["apikey"] == "synthetic-token") }
        if source == .openExchangeRates { #expect(request.headers["Authorization"] == "Token synthetic-token") }
    }

    @Test(arguments: [FXSource.exchangeRateOpen, .tbc])
    func unsupportedHistoryDoesNotRequest(_ source: FXSource) async throws {
        let recorder = FXRequestRecorder(fixture: "")
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        await #expect(throws: FXError.unsupported) {
            try await client(source, transport: recorder).fetch(FXQuery(source: source, period: .date(day)))
        }
        #expect(await recorder.recorded().isEmpty)
    }

    @Test(arguments: FXSource.allCases)
    func malformedResponsesFail(_ source: FXSource) async throws {
        await #expect(throws: FXError.invalidResponse) {
            try await client(source, transport: FXFixtureTransport("{}"))
                .fetch(FXQuery(source: source))
        }
    }

    @Test func missingCredentialDoesNotRequest() async throws {
        let recorder = FXRequestRecorder(fixture: "")
        let client = FXProviderClient(
            source: .currencyAPI, dependencies: FXDependencies(transport: recorder),
            options: try FXProviderOptions())
        await #expect(throws: FXError.missingCredential) { try await client.fetch(FXQuery(source: .currencyAPI)) }
        #expect(await recorder.recorded().isEmpty)
    }

    @Test(arguments: [401, 403, 429, 500]) func keylessHTTPFailures(_ status: Int) async throws {
        let expected: FXError = status == 429 ? .quotaExceeded : .http(status)
        await #expect(throws: expected) {
            try await client(.nbg, transport: FXFixtureTransport("private response body", status: status))
                .fetch(FXQuery(source: .nbg))
        }
    }

    @Test(arguments: [401, 403, 429, 500]) func keyedHTTPFailures(_ status: Int) async throws {
        let expected: FXError =
            switch status {
            case 429: .quotaExceeded
            case 500: .http(500)
            default: .unauthorized
            }
        await #expect(throws: expected) {
            try await client(.currencyAPI, transport: FXFixtureTransport("private response body", status: status))
                .fetch(FXQuery(source: .currencyAPI))
        }
    }

    @Test func decimalTokenPrecisionAndExponent() async throws {
        let payload = #"{"timestamp":1790985600,"base":"USD","rates":{"EUR":0.1234567890123456789012345678,"JPY":1e2}}"#
        let table = try await client(.openExchangeRates, transport: FXFixtureTransport(payload))
            .fetch(FXQuery(source: .openExchangeRates))
        #expect(
            table.observations.first { $0.quote.quote == "EUR" }?.quote.value.canonicalString
                == "0.1234567890123456789012345678")
        #expect(table.observations.first { $0.quote.quote == "JPY" }?.quote.value == ExactDecimal(integer: 100))
    }

    @Test func duplicateJSONKeysFail() async throws {
        let payload = #"{"timestamp":1790985600,"base":"USD","rates":{"EUR":0.8,"EUR":0.9}}"#
        await #expect(throws: FXError.invalidResponse) {
            try await client(.openExchangeRates, transport: FXFixtureTransport(payload))
                .fetch(FXQuery(source: .openExchangeRates))
        }
    }

    @Test(arguments: ["false", "null"])
    func absentProviderErrorAllowsRates(_ error: String) async throws {
        let payload = "{\"error\":\(error),\"timestamp\":1790985600,\"base\":\"USD\",\"rates\":{\"EUR\":0.8}}"
        let table = try await client(.openExchangeRates, transport: FXFixtureTransport(payload))
            .fetch(FXQuery(source: .openExchangeRates))
        #expect(table.observations.count == 1)
    }

    @Test func oversizedResponseFails() async throws {
        await #expect(throws: FXError.responseTooLarge) {
            try await client(.nbg, transport: FXFixtureTransport(String(repeating: "x", count: 4_000_001)))
                .fetch(FXQuery(source: .nbg))
        }
    }

    @Test func tbcOfficialHistoricalRead() async throws {
        let recorder = FXRequestRecorder(fixture: #"[{"currency":"USD","value":2.6}]"#)
        let day = try FinancialDate(year: 2026, month: 10, day: 1)
        let query = try FXQuery(source: .tbc, period: .date(day), variant: .tbcOfficial)
        let table = try await client(.tbc, transport: recorder).fetch(query)
        #expect(table.observations.first?.evidence.referenceDate == day)
        let request = try #require(await recorder.recorded().first)
        #expect(request.url.path == "/v1/exchange-rates/nbg")
        let items = URLComponents(url: request.url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(items.contains { $0.name == "date" && $0.value == "2026-10-01" })
    }

    @Test func tbcUnexpectedPivotFails() async throws {
        let payload = #"{"base":"USD","commercialRatesList":[{"currency":"EUR","buy":0.8,"sell":0.9}]}"#
        await #expect(throws: FXError.invalidResponse) {
            try await client(.tbc, transport: FXFixtureTransport(payload)).fetch(FXQuery(source: .tbc))
        }
    }

    @Test func bankBuyAndSellAreDistinct() async throws {
        let table = try await client(.tbc, transport: FXFixtureTransport(FXProviderTests.payload(.tbc)))
            .fetch(FXQuery(source: .tbc))
        #expect(Set(table.observations.map(\.evidence.kind)) == [.bankBuy, .bankSell])
        #expect(
            table.observations.first { $0.quote.base == "USD" && $0.evidence.kind == .bankBuy }?.quote.value
                == (try ExactDecimal("2.6")))
    }

    @Test func invalidXMLAndEntitiesFail() async throws {
        let payload =
            #"<!DOCTYPE root [<!ENTITY bad SYSTEM "https://example.invalid/private">]><ValCurs>&bad;</ValCurs>"#
        await #expect(throws: (any Error).self) {
            try await client(.cbr, transport: FXFixtureTransport(payload)).fetch(FXQuery(source: .cbr))
        }
    }

    @Test func treasuryUnknownIdentifierIsRetained() async throws {
        let payload = #"""
            {
              "data": [
                {
                  "country_currency_desc": "Unknown-Coin",
                  "exchange_rate": "123.456",
                  "record_date": "2026-09-30"
                }
              ],
              "meta": { "total-count": 1, "total-pages": 1 }
            }
            """#
        let table = try await client(.treasury, transport: FXFixtureTransport(payload)).fetch(
            FXQuery(source: .treasury))
        #expect(table.observations.isEmpty)
        #expect(table.unmapped.first?.identifier == "Unknown-Coin")
        #expect(table.unmapped.first?.value == (try ExactDecimal("123.456")))
    }

    @Test func boundedRangeDoesNotRequest() async throws {
        let recorder = FXRequestRecorder(fixture: "")
        let day = try FinancialDate(year: 2026, month: 1, day: 1)
        let range = try FinancialDateRange(start: day, end: day.adding(days: 32))
        await #expect(throws: FXError.resourceLimit) {
            try await client(.nbg, transport: recorder).fetch(FXQuery(source: .nbg, period: .range(range)))
        }
        #expect(await recorder.recorded().isEmpty)
    }

    @Test func cancelledTaskDoesNotRequest() async throws {
        let recorder = FXRequestRecorder(fixture: "")
        let operation = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await client(.nbg, transport: recorder).fetch(FXQuery(source: .nbg))
        }
        await #expect(throws: CancellationError.self) { try await operation.value }
        #expect(await recorder.recorded().isEmpty)
    }
}

/// A dated read of a timestamp-based provider must not return a publication from after the requested day (F168).
struct FXDatedTimestampTests {
    /// 2026-09-30T00:00:00Z, 2026-10-01T23:59:59Z and 2026-10-02T00:00:00Z.
    private static let september30 = (1_790_726_400, "2026-09-30T00:00:00Z")
    private static let lateOctober1 = (1_790_899_199, "2026-10-01T23:59:59Z")
    private static let october2 = (1_790_899_200, "2026-10-02T00:00:00Z")

    private func payload(_ source: FXSource, _ stamp: (Int, String)) -> String {
        switch source {
        case .openExchangeRates: return #"{"timestamp":\#(stamp.0),"base":"USD","rates":{"EUR":0.9}}"#
        case .exchangeRateHost:
            return #"{"success":true,"timestamp":\#(stamp.0),"source":"USD","quotes":{"USDEUR":0.9}}"#
        default:
            return #"{"meta":{"last_updated_at":"\#(stamp.1)"},"data":{"EUR":{"code":"EUR","value":0.9}}}"#
        }
    }

    private func read(_ source: FXSource, _ stamp: (Int, String)) async throws -> FXTable {
        try await fxClient(source, transport: FXFixtureTransport(payload(source, stamp)))
            .fetch(FXQuery(source: source, period: .date(fxDay(2026, 10, 1))))
    }

    private static let sources: [FXSource] = [.openExchangeRates, .exchangeRateHost, .currencyAPI]

    @Test(arguments: sources) func publicationAfterTheRequestedDayFails(_ source: FXSource) async throws {
        await #expect(throws: FXError.invalidResponse) { try await read(source, Self.october2) }
    }

    @Test(arguments: sources) func earlierPublicationKeepsItsOwnDate(_ source: FXSource) async throws {
        let table = try await read(source, Self.september30)
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 9, 30)])
    }

    @Test(arguments: sources) func publicationLateOnTheRequestedDayIsAccepted(_ source: FXSource) async throws {
        let table = try await read(source, Self.lateOctober1)
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 10, 1)])
    }
}

/// A bad value for a code outside the registry is ignored; a bad value for a registered code fails the read (F185).
struct FXRowValidationTests {
    private func rates(_ rates: String, source: FXSource = .openExchangeRates) async throws -> FXTable {
        let payload = #"{"timestamp":1790985600,"base":"USD","rates":\#(rates)}"#
        return try await fxClient(source, transport: FXFixtureTransport(payload)).fetch(FXQuery(source: source))
    }

    @Test(arguments: [
        #"{"XYZ":null,"EUR":0.9}"#, #"{"XAU":{"a":1},"EUR":0.9}"#, #"{"XYZ":true,"EUR":0.9}"#,
        #"{"XYZ":"n/a","EUR":0.9}"#, #"{"XYZ":0,"EUR":0.9}"#,
    ])
    func badValueForAnUnregisteredCodeKeepsTheOtherRows(_ rates: String) async throws {
        let table = try await self.rates(rates)
        #expect(table.observations.map(\.quote.quote) == ["EUR"])
    }

    @Test(arguments: [#"{"EUR":0}"#, #"{"EUR":-1}"#, #"{"EUR":1234567890123456789012345678901234567890}"#])
    func badValueForARegisteredCodeFailsTheRead(_ rates: String) async throws {
        await #expect(throws: FXError.invalidResponse) { try await self.rates(rates) }
    }

    @Test func nullNextUpdateIsAbsent() async throws {
        let payload = """
            {"result":"success","base_code":"USD","time_last_update_unix":1790985600,\
            "time_next_update_unix":null,"rates":{"EUR":0.9}}
            """
        let table = try await fxClient(.exchangeRateOpen, transport: FXFixtureTransport(payload))
            .fetch(FXQuery(source: .exchangeRateOpen))
        #expect(table.nextUpdateAt == nil)
        #expect(table.observations.count == 1)
    }

    @Test func nullItemDateKeepsTheBatchDate() async throws {
        let payload = """
            [{"date":"2026-10-03T00:00:00.000Z","currencies":[{"code":"USD","quantity":1,"rate":2.6,\
            "validFromDate":"2026-10-03T00:00:00.000Z","date":null}]}]
            """
        let table = try await fxClient(.nbg, transport: FXFixtureTransport(payload)).fetch(FXQuery(source: .nbg))
        #expect(table.observations.count == 1)
        #expect(table.observations.first?.evidence.publication?.rawDate == nil)
    }
}

/// Table order is a total order, so the same data in any input order gives the same table (F737).
struct FXTableOrderTests {
    @Test func nbgItemsThatTieOnEveryKeyUseTheRawDateText() async throws {
        let rawDates = (0..<8).map { "2026-10-03T00:00:00.00\($0)Z" }
        func table(_ order: [String]) async throws -> FXTable {
            let items = order.map {
                #"{"code":"USD","quantity":1,"rate":2.6,"validFromDate":"2026-10-03T00:00:00.000Z","date":"\#($0)"}"#
            }.joined(separator: ",")
            let payload = #"[{"date":"2026-10-03T00:00:00.000Z","currencies":[\#(items)]}]"#
            return try await fxClient(.nbg, transport: FXFixtureTransport(payload)).fetch(FXQuery(source: .nbg))
        }
        let forward = try await table(rawDates)
        let backward = try await table(rawDates.reversed())
        #expect(forward.observations.compactMap(\.evidence.publication?.rawDate) == rawDates)
        #expect(forward == backward)
    }

    @Test func treasuryUnmappedEntriesWithEqualIdentifiersKeepValueOrder() async throws {
        func table(_ values: [String]) async throws -> FXTable {
            let items = values.map {
                #"{"country_currency_desc":"Zimbabwe-Dollar","exchange_rate":"\#($0)","record_date":"2026-09-30"}"#
            }.joined(separator: ",")
            let body = #"{"data":[\#(items)],"meta":{"total-count":\#(values.count),"total-pages":1}}"#
            let transport = FXScriptedTransport { _ in SecureHTTPResponse(status: 200, data: Data(body.utf8)) }
            let period = try fxRange(fxDay(2026, 8, 2), fxDay(2026, 9, 30))
            return try await fxClient(.treasury, transport: transport)
                .fetch(FXQuery(source: .treasury, period: period))
        }
        let ascending = ["0.4", "0.5", "7"]
        let forward = try await table(ascending)
        let backward = try await table(ascending.reversed())
        #expect(forward.unmapped.compactMap(\.value?.canonicalString) == ascending)
        #expect(forward == backward)
    }
}

/// A provider instant before 1990-01-01 is a wrong answer, not a 1970 table (F209).
struct FXTimestampBoundTests {
    private func read(_ seconds: Int) async throws -> FXTable {
        let payload = #"{"timestamp":\#(seconds),"base":"USD","rates":{"EUR":0.9}}"#
        return try await fxClient(.openExchangeRates, transport: FXFixtureTransport(payload))
            .fetch(FXQuery(source: .openExchangeRates))
    }

    @Test(arguments: [0, 1, 631_151_999])
    func timestampBefore1990Fails(_ seconds: Int) async throws {
        await #expect(throws: FXError.invalidResponse) { try await read(seconds) }
    }

    @Test func timestampOnTheFirstDayOf1990IsAccepted() async throws {
        let table = try await read(631_152_000)
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(1990, 1, 1)])
    }
}
