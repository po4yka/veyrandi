import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// Expected values come from the provider documentation, not from the code under test.
struct FXGoldenTests {
    // MARK: ExchangeRate-API history (F166)

    /// Shaped like the documented historical response: the date is in year, month and day, with no timestamp.
    private func history(_ year: Int, _ month: Int, _ day: Int) -> String {
        """
        {"result":"success","documentation":"https://www.exchangerate-api.com/docs",\
        "terms_of_use":"https://www.exchangerate-api.com/terms","year":\(year),"month":\(month),"day":\(day),\
        "base_code":"USD","conversion_rates":{"USD":1,"EUR":0.9}}
        """
    }

    @Test func exchangeRateHistoryTakesTheDateFromTheResponseFields() async throws {
        let transport = FXFixtureTransport(history(2026, 10, 1))
        let day = try fxDay(2026, 10, 1)
        let table = try await fxClient(.exchangeRatePaid, transport: transport)
            .fetch(FXQuery(source: .exchangeRatePaid, period: .date(day)))
        let row = try #require(table.observations.first { $0.quote.quote == "EUR" })
        #expect(row.evidence.referenceDate == day)
        #expect(row.quote.value == (try ExactDecimal("0.9")))
        #expect(row.evidence.publication?.instant == nil)
        #expect(row.evidence.publication?.dateRole == .observation)
    }

    @Test func exchangeRateHistoryForAnotherDateFails() async throws {
        let transport = FXFixtureTransport(history(2026, 10, 2))
        await #expect(throws: FXError.invalidResponse) {
            try await fxClient(.exchangeRatePaid, transport: transport)
                .fetch(FXQuery(source: .exchangeRatePaid, period: .date(fxDay(2026, 10, 1))))
        }
    }

    @Test func exchangeRateHistoryRangeMergesEveryDay() async throws {
        let transport = FXScriptedTransport { request in
            let parts = request.url.path.split(separator: "/").suffix(3).compactMap { Int($0) }
            return FXHTTPResponse(status: 200, data: Data(history(parts[0], parts[1], parts[2]).utf8))
        }
        let period = try fxRange(fxDay(2026, 10, 1), fxDay(2026, 10, 3))
        let table = try await fxClient(.exchangeRatePaid, transport: transport)
            .fetch(FXQuery(source: .exchangeRatePaid, period: period))
        #expect(
            table.observations.filter { $0.quote.quote == "EUR" }.map(\.evidence.referenceDate) == [
                try fxDay(2026, 10, 1), try fxDay(2026, 10, 2), try fxDay(2026, 10, 3),
            ])
    }

    // MARK: Date role of timestamp rows (F202)

    @Test(arguments: [
        FXSource.exchangeRateOpen, .exchangeRatePaid, .openExchangeRates, .currencyAPI, .exchangeRateHost,
    ])
    func timestampRowsAreObservationDates(_ source: FXSource) async throws {
        let table = try await fxClient(source, transport: FXFixtureTransport(FXProviderTests.payload(source)))
            .fetch(FXQuery(source: source))
        #expect(!table.observations.isEmpty)
        for row in table.observations {
            #expect(row.evidence.publication?.dateRole == .observation)
            #expect(row.evidence.publication?.instant != nil)
        }
    }
}
