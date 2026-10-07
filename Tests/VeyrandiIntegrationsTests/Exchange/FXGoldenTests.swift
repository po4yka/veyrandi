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

    // MARK: NBG date prefix (F686)

    /// The reviewed NBG notes say to keep the written effective calendar date and the raw text. A Z-suffixed value
    /// that is not at midnight UTC therefore keeps its written day, and the raw item date stays in the publication.
    @Test func nbgKeepsTheWrittenDayOfANonMidnightTimestamp() async throws {
        let payload = """
            [{"date":"2026-10-03T00:00:00.000Z","currencies":[{"code":"USD","quantity":1,"rate":2.6,\
            "validFromDate":"2026-10-02T20:00:00.000Z","date":"2026-10-02T20:00:00.000Z"}]}]
            """
        let table = try await fxClient(.nbg, transport: FXFixtureTransport(payload)).fetch(FXQuery(source: .nbg))
        let row = try #require(table.observations.first)
        #expect(row.evidence.referenceDate == (try fxDay(2026, 10, 2)))
        #expect(row.evidence.publication?.rawDate == "2026-10-02T20:00:00.000Z")
        #expect(row.evidence.publication?.instant == nil)
    }

    // MARK: Frankfurter blend date (F203)

    @Test func frankfurterBlendKeepsTheAggregateDateAndEveryContributor() async throws {
        let payload = """
            [{"date":"2026-10-03","base":"USD","quote":"EUR","rate":0.9,"providers":[\
            {"key":"ECB","date":"2026-10-02","rate":0.91},\
            {"key":"CBR","date":"2026-09-30","rate":0.88,"excluded":true}]}]
            """
        let table = try await fxClient(.frankfurter, transport: FXFixtureTransport(payload))
            .fetch(FXQuery(source: .frankfurter))
        let evidence = try #require(table.observations.first?.evidence)
        #expect(evidence.referenceDate == (try fxDay(2026, 10, 3)))
        #expect(evidence.kind == .blendedReference)
        #expect(evidence.provider == "Frankfurter blend")
        #expect(evidence.contributors.map(\.provider) == ["ECB", "CBR"])
        #expect(evidence.contributors.map(\.date) == [try fxDay(2026, 10, 2), try fxDay(2026, 9, 30)])
        #expect(evidence.contributors.map(\.excluded) == [false, true])
    }

    @Test func frankfurterProviderVariantIsAnOfficialReference() async throws {
        let payload = #"[{"date":"2026-10-03","base":"USD","quote":"EUR","rate":0.9}]"#
        let query = try FXQuery(source: .frankfurter, variant: .provider("ecb"))
        let table = try await fxClient(.frankfurter, transport: FXFixtureTransport(payload)).fetch(query)
        let evidence = try #require(table.observations.first?.evidence)
        #expect(evidence.kind == .officialReference)
        #expect(evidence.provider == "ECB")
    }

    // MARK: Federal Reserve live header (F187)

    /// Shaped like the file that the Data Download Program served on 2026-10-07: every cell is quoted and the
    /// identifier label is `Unique Identifier: ` with a trailing space.
    @Test func federalReserveReadsTheLiveHeaderWithATrailingSpace() async throws {
        let csv = """
            "Series Description","Euro area / U.S. dollar","Canadian dollar / U.S. dollar"
            "Unit:","Currency:_Per_EUR","Currency:_Per_USD"
            "Multiplier:","1","1"
            "Currency:","EUR","CAD"
            "Unique Identifier: ","H10/H10/RXI$US_N.B.EU","H10/H10/RXI_N.B.CA"
            "Time Period","RXI$US_N.B.EU","RXI_N.B.CA"
            2026-10-02,1.1367,1.4169

            """
        let table = try await fxClient(.federalReserve, transport: FXFixtureTransport(csv))
            .fetch(FXQuery(source: .federalReserve))
        let rows = table.observations.sorted { $0.quote.base < $1.quote.base }
        #expect(rows.map(\.quote.base) == ["EUR", "USD"])
        #expect(rows.map(\.quote.quote) == ["USD", "CAD"])
        #expect(rows.map(\.quote.value) == [try ExactDecimal("1.1367"), try ExactDecimal("1.4169")])
    }

    // MARK: TBC official reads (F200, F201)

    @Test func tbcDatedOfficialReadLabelsTheRequestedDayAsUnconfirmed() async throws {
        let transport = FXFixtureTransport(#"[{"currency":"USD","value":2.6}]"#)
        let query = try FXQuery(source: .tbc, period: .date(fxDay(2026, 10, 1)), variant: .tbcOfficial)
        let row = try #require(try await fxClient(.tbc, transport: transport).fetch(query).observations.first)
        #expect(row.evidence.referenceDate == (try fxDay(2026, 10, 1)))
        #expect(row.evidence.publication?.dateRole == .observation)
        #expect(row.evidence.publication?.rawDate?.contains("unavailable") == true)
    }

    @Test func tbcLatestOfficialReadUsesTheRetrievalDay() async throws {
        let transport = FXFixtureTransport(#"[{"currency":"USD","value":2.6}]"#)
        let query = try FXQuery(source: .tbc, variant: .tbcOfficial)
        let row = try #require(try await fxClient(.tbc, transport: transport).fetch(query).observations.first)
        #expect(row.evidence.referenceDate == (try fxDay(2026, 10, 4)))
        #expect(row.evidence.publication?.dateRole == .observation)
    }

    @Test func tbcOfficialValueIsPerUnitWithNominalOne() async throws {
        let transport = FXFixtureTransport(#"[{"currency":"RUB","value":0.03}]"#)
        let query = try FXQuery(source: .tbc, variant: .tbcOfficial)
        let row = try #require(try await fxClient(.tbc, transport: transport).fetch(query).observations.first)
        #expect(row.quote.base == "RUB")
        #expect(row.quote.quote == "GEL")
        #expect(row.quote.value == (try ExactDecimal("0.03")))
        #expect(row.quote.nominal == ExactDecimal(integer: 1))
    }
}
