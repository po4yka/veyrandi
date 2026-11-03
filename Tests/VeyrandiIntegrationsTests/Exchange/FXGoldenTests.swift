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
            return SecureHTTPResponse(status: 200, data: Data(history(parts[0], parts[1], parts[2]).utf8))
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

    // MARK: Per-source golden rows (F184, F785)

    /// One line per observation: pair, value, nominal, reference date, kind and provider. The expected lines are
    /// worked by hand from the fixture text and the provider documentation, in the table order: date, base, quote,
    /// then kind.
    private func lines(_ table: FXTable) -> [String] {
        table.observations.map { row in
            let quote = row.quote
            return "\(quote.base)/\(quote.quote) \(quote.value.canonicalString) x\(quote.nominal.canonicalString) "
                + "\(FXDateText.string(row.evidence.referenceDate)) \(row.evidence.kind.rawValue) "
                + row.evidence.provider
        }
    }

    private func read(_ source: FXSource, _ payload: String, period: FXPeriod = .latest) async throws -> FXTable {
        try await fxClient(source, transport: FXFixtureTransport(payload))
            .fetch(FXQuery(source: source, period: period))
    }

    private func fixture(_ source: FXSource, _ period: FXPeriod = .latest) async throws -> [String] {
        lines(try await read(source, FXProviderTests.payload(source), period: period))
    }

    @Test func nbgFixtureReadsGelPerUnitOfEachCurrency() async throws {
        #expect(
            try await fixture(.nbg) == [
                "EUR/GEL 2.86 x1 2026-10-03 officialReference nbg",
                "USD/GEL 2.6 x1 2026-10-03 officialReference nbg",
            ])
    }

    @Test func nbgKeepsTheQuantityAsTheNominal() async throws {
        let payload = """
            [{"date":"2026-10-03T00:00:00.000Z","currencies":[\
            {"code":"JPY","quantity":100,"rate":1.8,"validFromDate":"2026-10-03T00:00:00.000Z"},\
            {"code":"RUB","quantity":100,"rate":3.25,"validFromDate":"2026-10-03T00:00:00.000Z"}]}]
            """
        #expect(
            lines(try await read(.nbg, payload)) == [
                "JPY/GEL 1.8 x100 2026-10-03 officialReference nbg",
                "RUB/GEL 3.25 x100 2026-10-03 officialReference nbg",
            ])
    }

    @Test func nbgDatedReadKeepsTheDateOfTheTableThatCameBack() async throws {
        let payload = """
            [{"date":"2026-09-15T00:00:00.000Z","currencies":[\
            {"code":"USD","quantity":1,"rate":2.7,"validFromDate":"2026-09-15T00:00:00.000Z"}]}]
            """
        let table = try await read(.nbg, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/GEL 2.7 x1 2026-09-15 officialReference nbg"])
    }

    @Test func cbrFixtureReadsRublesPerNominalWithADecimalComma() async throws {
        #expect(
            try await fixture(.cbr) == [
                "EUR/RUB 88 x1 2026-10-03 officialReference cbr",
                "USD/RUB 80 x1 2026-10-03 officialReference cbr",
            ])
    }

    @Test func cbrKeepsTheNominalOfAHundredUnitCurrency() async throws {
        let payload = """
            <ValCurs Date="03.10.2026"><Valute><CharCode>JPY</CharCode><Nominal>100</Nominal>\
            <Value>55,1234</Value></Valute></ValCurs>
            """
        #expect(lines(try await read(.cbr, payload)) == ["JPY/RUB 55.1234 x100 2026-10-03 officialReference cbr"])
    }

    @Test func cbrDatedReadKeepsTheDateOfTheTableThatCameBack() async throws {
        let payload = """
            <ValCurs Date="15.09.2026"><Valute><CharCode>USD</CharCode><Nominal>1</Nominal>\
            <Value>81,5</Value></Valute></ValCurs>
            """
        let table = try await read(.cbr, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/RUB 81.5 x1 2026-09-15 officialReference cbr"])
    }

    @Test func ecbFixtureReadsForeignUnitsPerEuro() async throws {
        #expect(try await fixture(.ecb) == ["EUR/USD 1.1 x1 2026-10-03 officialReference ecb"])
    }

    @Test func ecbDatedReadTakesTheLatestPublicationOnOrBeforeTheDay() async throws {
        let payload = """
            <Envelope><Cube>\
            <Cube time="2026-10-02"><Cube currency="USD" rate="1.12"/></Cube>\
            <Cube time="2026-09-30"><Cube currency="USD" rate="1.10"/><Cube currency="JPY" rate="160.5"/></Cube>\
            <Cube time="2026-09-29"><Cube currency="USD" rate="1.09"/></Cube>\
            </Cube></Envelope>
            """
        let table = try await read(.ecb, payload, period: .date(fxDay(2026, 10, 1)))
        #expect(
            lines(table) == [
                "EUR/JPY 160.5 x1 2026-09-30 officialReference ecb",
                "EUR/USD 1.1 x1 2026-09-30 officialReference ecb",
            ])
    }

    @Test func frankfurterFixtureReadsOneBlendedRowPerPair() async throws {
        #expect(try await fixture(.frankfurter) == ["USD/EUR 0.9 x1 2026-10-03 blendedReference Frankfurter blend"])
    }

    @Test func frankfurterDatedReadKeepsTheAggregateDate() async throws {
        let payload = #"[{"date":"2026-09-15","base":"USD","quote":"EUR","rate":0.88}]"#
        let table = try await read(.frankfurter, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/EUR 0.88 x1 2026-09-15 blendedReference Frankfurter blend"])
    }

    /// 1790985600 is 2026-10-03T00:00:00Z and 1791072000 is 2026-10-04T00:00:00Z.
    @Test(arguments: [
        (FXSource.exchangeRateOpen, true), (.exchangeRatePaid, false), (.openExchangeRates, false),
    ])
    func midpointFixturesReadUnitsPerBaseAtTheProviderInstant(_ source: FXSource, _ hasNextUpdate: Bool) async throws {
        let table = try await read(source, FXProviderTests.payload(source))
        #expect(lines(table) == ["USD/EUR 0.9 x1 2026-10-03 indicativeMidpoint \(source.rawValue)"])
        #expect(table.nextUpdateAt == (hasNextUpdate ? Date(timeIntervalSince1970: 1_791_072_000) : nil))
        #expect(table.observations.first?.evidence.publication?.instant == Date(timeIntervalSince1970: 1_790_985_600))
    }

    @Test func openExchangeRatesDatedReadKeepsTheProviderDay() async throws {
        let payload = #"{"timestamp":1789430400,"base":"USD","rates":{"EUR":0.88}}"#
        let table = try await read(.openExchangeRates, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/EUR 0.88 x1 2026-09-15 indicativeMidpoint openExchangeRates"])
    }

    @Test func currencyAPIFixtureReadsUnspecifiedKindAgainstUSD() async throws {
        #expect(try await fixture(.currencyAPI) == ["USD/EUR 0.9 x1 2026-10-03 unspecified currencyAPI"])
    }

    @Test func currencyAPIDatedReadKeepsTheDayOfTheTimestamp() async throws {
        let payload = #"{"meta":{"last_updated_at":"2026-09-15T23:59:59Z"},"data":{"EUR":{"code":"EUR","value":0.88}}}"#
        let table = try await read(.currencyAPI, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/EUR 0.88 x1 2026-09-15 unspecified currencyAPI"])
    }

    @Test func exchangeRateHostFixtureSplitsTheUSDEURPair() async throws {
        #expect(
            try await fixture(.exchangeRateHost) == ["USD/EUR 0.9 x1 2026-10-03 indicativeMidpoint exchangeRateHost"])
    }

    @Test func exchangeRateHostDatedReadKeepsTheProviderDay() async throws {
        let payload = #"{"success":true,"timestamp":1789430400,"source":"USD","quotes":{"USDEUR":0.88}}"#
        let table = try await read(.exchangeRateHost, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/EUR 0.88 x1 2026-09-15 indicativeMidpoint exchangeRateHost"])
    }

    /// `RXI$US` is US dollars per euro, so the base is EUR. `RXI` is Canadian dollars per US dollar, base USD.
    @Test func federalReserveFixtureReadsBothQuoteDirections() async throws {
        #expect(
            try await fixture(.federalReserve) == [
                "EUR/USD 1.1367 x1 2026-10-02 officialReference Federal Reserve H.10",
                "USD/CAD 1.4169 x1 2026-10-02 officialReference Federal Reserve H.10",
            ])
    }

    @Test func federalReserveDatedReadDropsNoDataCellsFromTheLatestDayOnOrBefore() async throws {
        let csv = """
            "Series Description","Euro area / U.S. dollar","Canadian dollar / U.S. dollar"
            "Unit:","Currency:_Per_EUR","Currency:_Per_USD"
            "Multiplier:","1","1"
            "Currency:","EUR","CAD"
            "Unique Identifier: ","H10/H10/RXI$US_N.B.EU","H10/H10/RXI_N.B.CA"
            "Time Period","RXI$US_N.B.EU","RXI_N.B.CA"
            2026-09-30,1.1300,1.4200
            2026-10-01,ND,1.4150
            """
        let table = try await read(.federalReserve, csv, period: .date(fxDay(2026, 10, 2)))
        #expect(lines(table) == ["USD/CAD 1.415 x1 2026-10-01 officialReference Federal Reserve H.10"])
    }

    @Test func treasuryFixtureReadsForeignUnitsPerUSDAsReporting() async throws {
        let table = try await read(.treasury, FXProviderTests.payload(.treasury))
        #expect(lines(table) == ["USD/EUR 0.9 x1 2026-09-30 reporting US Treasury"])
        #expect(table.observations.first?.evidence.publication?.dateRole == .reporting)
        #expect(table.unmapped.isEmpty)
    }

    @Test func treasuryDatedReadKeepsTheQuarterEndThatCameBack() async throws {
        let payload = FXProviderTests.payload(.treasury).replacingOccurrences(of: "2026-09-30", with: "2026-06-30")
        let table = try await read(.treasury, payload, period: .date(fxDay(2026, 9, 15)))
        #expect(lines(table) == ["USD/EUR 0.9 x1 2026-06-30 reporting US Treasury"])
    }

    @Test func tbcFixtureKeepsBuyAndSellAsSeparateRowsOnTheRetrievalDay() async throws {
        #expect(
            try await fixture(.tbc) == [
                "EUR/GEL 2.86 x1 2026-10-04 bankBuy tbc",
                "EUR/GEL 2.97 x1 2026-10-04 bankSell tbc",
                "USD/GEL 2.6 x1 2026-10-04 bankBuy tbc",
                "USD/GEL 2.7 x1 2026-10-04 bankSell tbc",
            ])
    }
}
