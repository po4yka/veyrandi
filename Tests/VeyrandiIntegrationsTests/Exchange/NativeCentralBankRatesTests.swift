import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// Owner decision 2026-11-09: a feed reads only its bank, with no key, and gives official rates against the bank
/// currency. Payloads follow the documented formats.
struct NativeCentralBankRatesTests {
    private func rates(
        _ feed: NativeRateFeed, _ payload: String
    ) async throws -> (rates: [ExchangeRateBasis], requests: [SecureHTTPRequest]) {
        let transport = FXScriptedTransport { _ in SecureHTTPResponse(status: 200, data: Data(payload.utf8)) }
        let client = try fxClient(feed.source, transport: transport)
        let reader = NativeCentralBankRates(clients: [feed: client])
        let rates = try await reader.latest(feed, asOf: fxDay(2026, 10, 3))
        return (rates, await transport.recorded())
    }

    private func line(_ rate: ExchangeRateBasis) -> String {
        "\(rate.pair.source.code)/\(rate.pair.destination.code) \(rate.rate.canonicalString) "
            + "\(rate.provenance.source) \(rate.provenance.date) manual=\(rate.provenance.manualOverride)"
    }

    @Test func nbgGivesLariPerOneUnitAndAsksOnlyTheBank() async throws {
        let payload = """
            [{"date":"2026-10-03T00:00:00.000Z","currencies":[\
            {"code":"JPY","quantity":100,"rate":1.8,"validFromDate":"2026-10-03T00:00:00.000Z"},\
            {"code":"USD","quantity":1,"rate":2.6,"validFromDate":"2026-10-03T00:00:00.000Z"}]}]
            """
        let result = try await rates(.nbg, payload)
        let day = try fxDay(2026, 10, 3)
        #expect(
            result.rates.map(line).sorted() == [
                "JPY/GEL 0.018 National Bank of Georgia \(day) manual=false",
                "USD/GEL 2.6 National Bank of Georgia \(day) manual=false",
            ])
        #expect(result.requests.map(\.url.host) == ["nbg.gov.ge"])
        #expect(result.requests.allSatisfy { $0.headers["Authorization"] == nil && $0.body == nil })
    }

    @Test func cbrGivesRublesPerOneUnit() async throws {
        let payload = """
            <ValCurs Date="03.10.2026"><Valute><CharCode>JPY</CharCode><Nominal>100</Nominal>\
            <Value>55,1234</Value></Valute></ValCurs>
            """
        let result = try await rates(.cbr, payload)
        #expect(result.rates.map(line) == ["JPY/RUB 0.551234 Bank of Russia \(try fxDay(2026, 10, 3)) manual=false"])
        #expect(result.requests.map(\.url.host) == ["www.cbr.ru"])
    }

    @Test func ecbGivesForeignUnitsPerEuro() async throws {
        let payload = """
            <Envelope><Cube><Cube time="2026-10-03"><Cube currency="USD" rate="1.1"/></Cube></Cube></Envelope>
            """
        let result = try await rates(.ecb, payload)
        #expect(
            result.rates.map(line) == ["EUR/USD 1.1 European Central Bank \(try fxDay(2026, 10, 3)) manual=false"])
        #expect(result.requests.map(\.url.host) == ["www.ecb.europa.eu"])
        #expect(result.rates.allSatisfy { NativeCurrencyPreferences.isFeedRate($0, of: .ecb) })
    }

    @Test func aFeedWithoutAClientIsRefused() async {
        await #expect(throws: FXError.sourceDisabled) {
            try await NativeCentralBankRates(clients: [:]).latest(.ecb, asOf: fxDay(2026, 10, 3))
        }
    }
}
