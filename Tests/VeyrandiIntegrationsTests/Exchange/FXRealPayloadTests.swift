import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// Payloads in the form that the providers send, not in the short form of the other tests.
struct FXRealPayloadTests {
    /// Three rows and the `meta` and `links` fields of the Fiscal Data answer of 2026-11-18. The counts are those
    /// of this excerpt; the full answer had 169 rows for this record date.
    static let treasury = """
        {"data":[\
        {"record_date":"2026-09-30","country":"Afghanistan","currency":"Afghani",\
        "country_currency_desc":"Afghanistan-Afghani","exchange_rate":"65.15","effective_date":"2026-09-30",\
        "src_line_nbr":"1","record_fiscal_year":"2026","record_fiscal_quarter":"4","record_calendar_year":"2026",\
        "record_calendar_quarter":"3","record_calendar_month":"09","record_calendar_day":"30"},\
        {"record_date":"2026-09-30","country":"Euro Zone","currency":"Euro",\
        "country_currency_desc":"Euro Zone-Euro","exchange_rate":"0.881","effective_date":"2026-09-30",\
        "src_line_nbr":"54","record_fiscal_year":"2026","record_fiscal_quarter":"4","record_calendar_year":"2026",\
        "record_calendar_quarter":"3","record_calendar_month":"09","record_calendar_day":"30"},\
        {"record_date":"2026-09-30","country":"Georgia","currency":"Lari",\
        "country_currency_desc":"Georgia-Lari","exchange_rate":"2.567","effective_date":"2026-09-30",\
        "src_line_nbr":"58","record_fiscal_year":"2026","record_fiscal_quarter":"4","record_calendar_year":"2026",\
        "record_calendar_quarter":"3","record_calendar_month":"09","record_calendar_day":"30"}],\
        "meta":{"count":3,"labels":{"record_date":"Record Date","exchange_rate":"Exchange Rate"},\
        "dataTypes":{"record_date":"DATE","exchange_rate":"NUMBER","src_line_nbr":"INTEGER"},\
        "dataFormats":{"record_date":"YYYY-MM-DD","exchange_rate":"10.2"},"total-count":3,"total-pages":1},\
        "links":{"self":"&page%5Bnumber%5D=1&page%5Bsize%5D=400","first":"&page%5Bnumber%5D=1&page%5Bsize%5D=400",\
        "prev":null,"next":null,"last":"&page%5Bnumber%5D=1&page%5Bsize%5D=400"}}
        """

    @Test func treasuryLatestReadsTheRealAnswerShape() async throws {
        let transport = FXScriptedTransport { _ in
            SecureHTTPResponse(status: 200, data: Data(Self.treasury.utf8))
        }
        let table = try await fxClient(.treasury, transport: transport).fetch(FXQuery(source: .treasury))
        let lines = table.observations.map {
            "\($0.quote.base)/\($0.quote.quote) \($0.quote.value.canonicalString) \($0.evidence.referenceDate)"
        }
        let day = try fxDay(2026, 9, 30)
        #expect(lines.sorted() == ["USD/EUR 0.881 \(day)", "USD/GEL 2.567 \(day)"])
        #expect(table.unmapped.map(\.identifier) == ["Afghanistan-Afghani"])
        // The snapshot asks for the one record date that the newest row has.
        #expect(await transport.recorded().last?.parameter("filter") == "record_date:eq:2026-09-30")
    }

    /// The Bank of Russia sends `windows-1251` and names each currency in Russian.
    static let cbr = """
        <?xml version="1.0" encoding="windows-1251"?>\
        <ValCurs Date="03.10.2026" name="Foreign Currency Market">\
        <Valute ID="R01235"><NumCode>840</NumCode><CharCode>USD</CharCode><Nominal>1</Nominal>\
        <Name>Доллар США</Name><Value>81,2345</Value><VunitRate>81,2345</VunitRate></Valute>\
        <Valute ID="R01820"><NumCode>392</NumCode><CharCode>JPY</CharCode><Nominal>100</Nominal>\
        <Name>Японских иен</Name><Value>55,1234</Value><VunitRate>0,551234</VunitRate></Valute>\
        </ValCurs>
        """

    @Test func cbrReadsAWindows1251Payload() async throws {
        let data = try #require(Self.cbr.data(using: .windowsCP1251))
        // The bytes are not UTF-8, so the test fails if the reader ignores the declared encoding.
        #expect(String(data: data, encoding: .utf8) == nil)
        let transport = FXScriptedTransport { _ in SecureHTTPResponse(status: 200, data: data) }
        let table = try await fxClient(.cbr, transport: transport, now: FXTestClock.october3)
            .fetch(FXQuery(source: .cbr))
        let lines = table.observations.map {
            "\($0.quote.base)/\($0.quote.quote) \($0.quote.value.canonicalString) x\($0.quote.nominal.canonicalString)"
        }
        #expect(lines.sorted() == ["JPY/RUB 55.1234 x100", "USD/RUB 81.2345 x1"])
        #expect(table.observations.allSatisfy { $0.evidence.referenceDate == (try? fxDay(2026, 10, 3)) })
    }

    // MARK: A nominal that is not a power of ten

    private func perUnit(nominal: String, value: String) async throws -> [String] {
        let payload = """
            <ValCurs Date="03.10.2026"><Valute><CharCode>USD</CharCode><Nominal>\(nominal)</Nominal>\
            <Value>\(value)</Value></Valute><Valute><CharCode>EUR</CharCode><Nominal>1</Nominal>\
            <Value>90,5</Value></Valute></ValCurs>
            """
        let transport = FXScriptedTransport { _ in SecureHTTPResponse(status: 200, data: Data(payload.utf8)) }
        let reader = NativeCentralBankRates(clients: [.cbr: try fxClient(.cbr, transport: transport)])
        return try await reader.latest(.cbr, asOf: fxDay(2026, 10, 3))
            .map { "\($0.pair.source.code) \($0.rate.canonicalString)" }.sorted()
    }

    /// 2 and 5 divide a power of ten, so the rate of one unit is an exact decimal.
    @Test(arguments: [("5", "91,2345", "18.2469"), ("50", "91,2345", "1.82469"), ("250", "100", "0.4")])
    func aNominalOfTwosAndFivesGivesAnExactRate(nominal: String, value: String, rate: String) async throws {
        #expect(try await perUnit(nominal: nominal, value: value) == ["EUR 90.5", "USD \(rate)"])
    }

    /// One third has no exact decimal, so the row is left out and the other rows stay.
    @Test(arguments: ["3", "7", "30"])
    func aNominalWithAnotherFactorIsLeftOut(nominal: String) async throws {
        #expect(try await perUnit(nominal: nominal, value: "91,2345") == ["EUR 90.5"])
    }
}
