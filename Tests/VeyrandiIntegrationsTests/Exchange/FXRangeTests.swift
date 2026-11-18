import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

struct FXRangeTests {
    private func ok(_ body: String) -> SecureHTTPResponse { SecureHTTPResponse(status: 200, data: Data(body.utf8)) }

    @Test func rangeReadsStopAtTheDayAfterTheRetrievalDay() async throws {
        let transport = FXScriptedTransport { _ in ok(FXProviderTests.payload(.nbg)) }
        let period = try fxRange(fxDay(2026, 10, 1), fxDay(2026, 10, 24))
        _ = try await fxClient(.nbg, transport: transport, now: FXTestClock.october4)
            .fetch(FXQuery(source: .nbg, period: period))
        let dates = await transport.recorded().compactMap { $0.parameter("date") }
        #expect(dates == ["2026-10-01", "2026-10-02", "2026-10-03", "2026-10-04", "2026-10-05"])
    }

    @Test(arguments: [FXSource.openExchangeRates, .currencyAPI, .exchangeRateHost, .frankfurter])
    func sourcesThatCannotPublishAheadStopAtTheRetrievalDay(_ source: FXSource) async throws {
        let transport = FXScriptedTransport { _ in ok(FXProviderTests.payload(source)) }
        let period = try fxRange(fxDay(2026, 10, 3), fxDay(2026, 10, 8))
        _ = try? await fxClient(source, transport: transport, now: FXTestClock.october4)
            .fetch(FXQuery(source: source, period: period))
        let urls = await transport.recorded().map(\.url.absoluteString)
        #expect(urls.count == 2)
        #expect(urls.allSatisfy { !$0.contains("2026-10-05") && !$0.contains("2026-10-06") })
    }

    @Test func rangeEntirelyInTheFutureIsEmptyWithoutRequests() async throws {
        let transport = FXScriptedTransport { _ in ok(FXProviderTests.payload(.nbg)) }
        let period = try fxRange(fxDay(2026, 10, 10), fxDay(2026, 10, 12))
        let table = try await fxClient(.nbg, transport: transport).fetch(FXQuery(source: .nbg, period: period))
        #expect(table.observations.isEmpty)
        #expect(await transport.recorded().isEmpty)
    }

    @Test func oneFailedDayFailsTheWholeRead() async throws {
        let transport = FXScriptedTransport { request in
            request.parameter("date") == "2026-10-02"
                ? SecureHTTPResponse(status: 500, data: Data()) : ok(FXProviderTests.payload(.nbg))
        }
        let period = try fxRange(fxDay(2026, 10, 1), fxDay(2026, 10, 3))
        await #expect(throws: FXError.http(500)) {
            try await fxClient(.nbg, transport: transport).fetch(FXQuery(source: .nbg, period: period))
        }
    }

    // MARK: Next-day publication (F199)

    private func nbg(_ date: String) -> SecureHTTPResponse {
        ok(
            """
            [{"date":"\(date)T00:00:00.000Z","currencies":[{"code":"USD","quantity":1,"rate":2.6,\
            "validFromDate":"\(date)T00:00:00.000Z"}]}]
            """)
    }

    private func cbr(_ date: String) -> SecureHTTPResponse {
        ok(
            """
            <ValCurs Date="\(date)"><Valute><CharCode>USD</CharCode><Nominal>1</Nominal>\
            <Value>80,00</Value></Valute></ValCurs>
            """)
    }

    @Test func nbgLatestAfterTheRetrievalDayAlsoReadsTheTableInForce() async throws {
        let transport = FXScriptedTransport { [self] request in
            request.parameter("date") == nil ? nbg("2026-10-04") : nbg("2026-10-03")
        }
        let table = try await fxClient(.nbg, transport: transport, now: FXTestClock.october3)
            .fetch(FXQuery(source: .nbg))
        let requests = await transport.recorded()
        #expect(requests.map { $0.parameter("date") } == [nil, "2026-10-03"])
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 10, 3), try fxDay(2026, 10, 4)])
    }

    @Test func cbrLatestAfterTheRetrievalDayAlsoReadsTheTableInForce() async throws {
        let transport = FXScriptedTransport { [self] request in
            request.parameter("date_req") == nil ? cbr("04.10.2026") : cbr("03.10.2026")
        }
        let table = try await fxClient(.cbr, transport: transport, now: FXTestClock.october3)
            .fetch(FXQuery(source: .cbr))
        #expect(await transport.recorded().map { $0.parameter("date_req") } == [nil, "03/10/2026"])
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 10, 3), try fxDay(2026, 10, 4)])
    }

    @Test func nbgLatestOnTheRetrievalDayIsOneRequest() async throws {
        let transport = FXScriptedTransport { [self] _ in nbg("2026-10-03") }
        _ = try await fxClient(.nbg, transport: transport, now: FXTestClock.october3).fetch(FXQuery(source: .nbg))
        #expect(await transport.recorded().count == 1)
    }

    @Test func followUpReadCountsAgainstTheRequestBudget() async throws {
        let transport = FXScriptedTransport { [self] _ in nbg("2026-10-04") }
        await #expect(throws: FXError.resourceLimit) {
            try await fxClient(.nbg, transport: transport, now: FXTestClock.october3, maximumRequests: 1)
                .fetch(FXQuery(source: .nbg))
        }
    }

    // MARK: A single date ahead of the retrieval day

    @Test(arguments: [FXSource.frankfurter, .currencyAPI, .exchangeRateHost])
    func singleDateAfterTheRetrievalDayAsksForTheRetrievalDay(_ source: FXSource) async throws {
        let transport = FXScriptedTransport { _ in ok(FXProviderTests.payload(source)) }
        _ = try? await fxClient(source, transport: transport, now: FXTestClock.october3)
            .fetch(FXQuery(source: source, period: .date(fxDay(2026, 10, 4))))
        #expect(await transport.recorded().map { $0.parameter("date") } == ["2026-10-03"])
    }

    @Test func nbgSingleDateReachesOneDayPastTheRetrievalDay() async throws {
        let transport = FXScriptedTransport { [self] _ in nbg("2026-10-04") }
        _ = try await fxClient(.nbg, transport: transport, now: FXTestClock.october3)
            .fetch(FXQuery(source: .nbg, period: .date(fxDay(2026, 10, 6))))
        #expect(await transport.recorded().map { $0.parameter("date") } == ["2026-10-04"])
    }

    // MARK: Federal Reserve windows (F188)

    private static let federalReserveHeader = """
        Series Description,Euro per US dollar
        Unit:,Currency
        Multiplier:,One
        Currency:,EUR
        Unique Identifier:,H10/H10/RXI$US_N.B.EU
        Time Period,RXI_N.B.EU

        """

    @Test func federalReserveWeekendDateReadsTheWindowBeforeIt() async throws {
        let transport = FXScriptedTransport { [self] _ in ok(Self.federalReserveHeader + "2026-10-02,1.10\n") }
        let query = try FXQuery(source: .federalReserve, period: .date(fxDay(2026, 10, 3)))
        let table = try await fxClient(.federalReserve, transport: transport).fetch(query)
        let request = try #require(await transport.recorded().first)
        #expect(request.parameter("from") == "09/23/2026")
        #expect(request.parameter("to") == "10/03/2026")
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 10, 2)])
    }

    @Test func federalReserveRangeIsOneRequestForTheRange() async throws {
        let rows = "2026-09-03,1.20\n2026-09-30,1.12\n2026-10-02,1.10\n"
        let transport = FXScriptedTransport { [self] _ in ok(Self.federalReserveHeader + rows) }
        let period = try fxRange(fxDay(2026, 9, 4), fxDay(2026, 10, 3))
        let table = try await fxClient(.federalReserve, transport: transport, maximumRequests: 4)
            .fetch(FXQuery(source: .federalReserve, period: period))
        let requests = await transport.recorded()
        #expect(requests.count == 1)
        #expect(requests.first?.parameter("from") == "09/04/2026")
        #expect(requests.first?.parameter("to") == "10/03/2026")
        // The link that the Data Download Program publishes: an empty `lastobs` and no `type`.
        #expect(requests.first?.parameter("lastobs") == "")
        #expect(requests.first?.parameter("type") == nil)
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 9, 30), try fxDay(2026, 10, 2)])
    }

    @Test func federalReserveWindowWithoutRowsIsEmpty() async throws {
        let transport = FXScriptedTransport { [self] _ in ok(Self.federalReserveHeader) }
        let query = try FXQuery(source: .federalReserve, period: .date(fxDay(2026, 10, 3)))
        let table = try await fxClient(.federalReserve, transport: transport).fetch(query)
        #expect(table.observations.isEmpty)
    }
}

struct FXRangeMergeTests {
    @Test func ecbRangeKeepsOnlyTheDatesInsideIt() async throws {
        let history = """
            <Envelope><Cube>\
            <Cube time="2026-10-02"><Cube currency="USD" rate="1.12" /></Cube>\
            <Cube time="2026-10-01"><Cube currency="USD" rate="1.11" /></Cube>\
            <Cube time="2026-09-30"><Cube currency="USD" rate="1.10" /></Cube>\
            </Cube></Envelope>
            """
        let transport = FXScriptedTransport { _ in SecureHTTPResponse(status: 200, data: Data(history.utf8)) }
        let period = try fxRange(fxDay(2026, 10, 1), fxDay(2026, 10, 2))
        let table = try await fxClient(.ecb, transport: transport).fetch(FXQuery(source: .ecb, period: period))
        #expect(
            Set(table.observations.map(\.evidence.referenceDate)) == [try fxDay(2026, 10, 1), try fxDay(2026, 10, 2)])
        #expect(await transport.recorded().count == 1)
    }

    @Test func daysOfAPerDayRangeMergeIntoOneTable() async throws {
        let transport = FXScriptedTransport { request in
            let date = request.parameter("date") ?? ""
            let body =
                "[{\"date\":\"\(date)T00:00:00.000Z\",\"currencies\":[{\"code\":\"USD\",\"quantity\":1,\"rate\":2.6,"
                + "\"validFromDate\":\"\(date)T00:00:00.000Z\"}]}]"
            return SecureHTTPResponse(status: 200, data: Data(body.utf8))
        }
        let period = try fxRange(fxDay(2026, 10, 1), fxDay(2026, 10, 3))
        let table = try await fxClient(.nbg, transport: transport).fetch(FXQuery(source: .nbg, period: period))
        #expect(
            table.observations.map(\.evidence.referenceDate) == [
                try fxDay(2026, 10, 1), try fxDay(2026, 10, 2), try fxDay(2026, 10, 3),
            ])
        #expect(await transport.recorded().count == 3)
    }
}
