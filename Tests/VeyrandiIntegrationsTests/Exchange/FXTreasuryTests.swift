import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

struct FXTreasuryTests {
    static func json(_ rows: [(label: String, date: String)], pages: Int = 1) -> FXHTTPResponse {
        let items = rows.map {
            #"{"country_currency_desc":"\#($0.label)","exchange_rate":"0.9","record_date":"\#($0.date)"}"#
        }.joined(separator: ",")
        let body = #"{"data":[\#(items)],"meta":{"total-pages":\#(pages)}}"#
        return FXHTTPResponse(status: 200, data: Data(body.utf8))
    }

    @Test func sixtyDayRangeIsOneWindowedRequest() async throws {
        let transport = FXScriptedTransport { _ in Self.json([("Euro Zone-Euro", "2026-09-30")]) }
        let period = try fxRange(fxDay(2026, 8, 2), fxDay(2026, 9, 30))
        let table = try await fxClient(.treasury, transport: transport)
            .fetch(FXQuery(source: .treasury, period: period))
        let requests = await transport.recorded()
        #expect(requests.count == 1)
        #expect(requests.first?.parameter("filter") == "record_date:gte:2026-08-02,record_date:lte:2026-09-30")
        #expect(table.observations.map(\.quote.quote) == ["EUR"])
    }

    @Test func rangePagesAreFollowed() async throws {
        let transport = FXScriptedTransport { request in
            request.parameter("page[number]") == "2"
                ? Self.json([("Georgia-Lari", "2026-09-30")], pages: 2)
                : Self.json([("Euro Zone-Euro", "2026-09-30")], pages: 2)
        }
        let period = try fxRange(fxDay(2026, 8, 2), fxDay(2026, 9, 30))
        let table = try await fxClient(.treasury, transport: transport)
            .fetch(FXQuery(source: .treasury, period: period))
        #expect(await transport.recorded().compactMap { $0.parameter("page[number]") } == ["1", "2"])
        #expect(Set(table.observations.map(\.quote.quote)) == ["EUR", "GEL"])
    }

    @Test func yearLongRangeFitsASingleRequestBudget() async throws {
        let transport = FXScriptedTransport { _ in Self.json([("Euro Zone-Euro", "2026-09-30")]) }
        let period = try fxRange(fxDay(2025, 9, 30), fxDay(2026, 9, 30))
        let table = try await fxClient(.treasury, transport: transport, maximumRequests: 1)
            .fetch(FXQuery(source: .treasury, period: period))
        #expect(await transport.recorded().count == 1)
        #expect(table.observations.count == 1)
    }

    @Test(arguments: [FXPeriod.latest, .date(try! FinancialDate(year: 2026, month: 9, day: 30))])
    func snapshotNeedsTwoRequestsAndChecksBeforeSending(_ period: FXPeriod) async throws {
        let transport = FXScriptedTransport { _ in Self.json([("Euro Zone-Euro", "2026-09-30")]) }
        await #expect(throws: FXError.resourceLimit) {
            try await fxClient(.treasury, transport: transport, maximumRequests: 1)
                .fetch(FXQuery(source: .treasury, period: period))
        }
        #expect(await transport.recorded().isEmpty)
    }

    @Test func rangeKeepsUnmappedEvidenceInsideThePeriodOnly() async throws {
        let transport = FXScriptedTransport { _ in
            Self.json([
                ("Unknown-Coin", "2026-06-30"), ("Euro Zone-Euro", "2026-06-30"),
                ("Unknown-Coin", "2026-09-30"), ("Euro Zone-Euro", "2026-09-30"),
            ])
        }
        let period = try fxRange(fxDay(2026, 8, 2), fxDay(2026, 9, 30))
        let table = try await fxClient(.treasury, transport: transport)
            .fetch(FXQuery(source: .treasury, period: period))
        #expect(table.observations.map(\.evidence.referenceDate) == [try fxDay(2026, 9, 30)])
        #expect(table.unmapped.map(\.date) == [try fxDay(2026, 9, 30)])
    }
}
