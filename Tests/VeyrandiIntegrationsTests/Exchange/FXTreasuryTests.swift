import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

struct FXTreasuryTests {
    /// A Fiscal Data page. `totalCount` defaults to the number of rows; `withTotal: false` leaves the field out.
    static func json(
        _ rows: [(label: String, date: String)], pages: Int = 1, totalCount: Int? = nil, withTotal: Bool = true
    ) -> SecureHTTPResponse {
        body(rows.map { ($0.label, $0.date, "0.9") }, pages: pages, totalCount: totalCount, withTotal: withTotal)
    }

    static func body(
        _ rows: [(label: String, date: String, rate: String?)], pages: Int = 1, totalCount: Int? = nil,
        withTotal: Bool = true
    ) -> SecureHTTPResponse {
        let items = rows.map { row in
            let rate = row.rate.map { #","exchange_rate":"\#($0)""# } ?? ""
            return #"{"country_currency_desc":"\#(row.label)","record_date":"\#(row.date)"\#(rate)}"#
        }.joined(separator: ",")
        let total = withTotal ? #""total-count":\#(totalCount ?? rows.count),"# : ""
        let text = #"{"data":[\#(items)],"meta":{\#(total)"total-pages":\#(pages)}}"#
        return SecureHTTPResponse(status: 200, data: Data(text.utf8))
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
                ? Self.json([("Georgia-Lari", "2026-09-30")], pages: 2, totalCount: 2)
                : Self.json([("Euro Zone-Euro", "2026-09-30")], pages: 2, totalCount: 2)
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

    @Test func insufficientBudgetStopsBeforeSendingUnfundedRequests() async throws {
        let day = try fxDay(2026, 9, 30)
        let range = try fxRange(fxDay(2026, 8, 2), day)
        let cases: [(period: FXPeriod, budget: Int, expectedRequests: Int)] = [
            (.latest, 1, 0), (.date(day), 1, 0),
            (.latest, 2, 2), (.date(day), 2, 2), (range, 1, 1),
        ]
        for item in cases {
            let transport = FXScriptedTransport { _ in
                Self.json([("Euro Zone-Euro", "2026-09-30")], pages: 2, totalCount: 2)
            }
            await #expect(throws: FXError.resourceLimit) {
                try await fxClient(.treasury, transport: transport, maximumRequests: item.budget)
                    .fetch(FXQuery(source: .treasury, period: item.period))
            }
            #expect(await transport.recorded().count == item.expectedRequests)
        }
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

    // MARK: Page order and completeness (F190)

    private func snapshotClient(
        _ transport: FXScriptedTransport, mappings: [String: String] = [:]
    ) throws -> FXProviderClient {
        FXProviderClient(
            source: .treasury,
            dependencies: FXDependencies(transport: transport, now: { FXTestClock.october4 }),
            options: try FXProviderOptions(treasuryMappings: mappings))
    }

    @Test func pageRequestsSortByDateAndThenByCurrencyDescription() async throws {
        let transport = FXScriptedTransport { _ in Self.json([("Euro Zone-Euro", "2026-09-30")]) }
        _ = try await fxClient(.treasury, transport: transport).fetch(FXQuery(source: .treasury))
        let requests = await transport.recorded()
        #expect(requests.count == 2)
        #expect(requests.allSatisfy { $0.parameter("sort") == "-record_date,country_currency_desc" })
    }

    @Test func pagesThatHoldFewerRowsThanTheTotalFail() async throws {
        for period in [FXPeriod.latest, try fxRange(fxDay(2026, 8, 2), fxDay(2026, 9, 30))] {
            let transport = FXScriptedTransport { request in
                request.parameter("page[number]") == "2"
                    ? Self.json([("Georgia-Lari", "2026-09-30")], pages: 2, totalCount: 4)
                    : Self.json(
                        [("Euro Zone-Euro", "2026-09-30"), ("Japan-Yen", "2026-09-30")], pages: 2, totalCount: 4)
            }
            await #expect(throws: FXError.invalidResponse) {
                try await fxClient(.treasury, transport: transport)
                    .fetch(FXQuery(source: .treasury, period: period))
            }
        }
    }

    @Test func pagesWithoutATotalCountFail() async throws {
        for period in [FXPeriod.latest, try fxRange(fxDay(2026, 8, 2), fxDay(2026, 9, 30))] {
            let transport = FXScriptedTransport { _ in
                Self.json([("Euro Zone-Euro", "2026-09-30")], withTotal: false)
            }
            await #expect(throws: FXError.invalidResponse) {
                try await fxClient(.treasury, transport: transport)
                    .fetch(FXQuery(source: .treasury, period: period))
            }
        }
    }

    @Test func pagesThatMatchTheTotalCountSucceed() async throws {
        let transport = FXScriptedTransport { request in
            request.parameter("page[number]") == "2"
                ? Self.json([("Georgia-Lari", "2026-09-30")], pages: 2, totalCount: 3)
                : Self.json([("Euro Zone-Euro", "2026-09-30"), ("Japan-Yen", "2026-09-30")], pages: 2, totalCount: 3)
        }
        let table = try await fxClient(.treasury, transport: transport).fetch(FXQuery(source: .treasury))
        #expect(Set(table.observations.map(\.quote.quote)) == ["EUR", "GEL", "JPY"])
    }

    // MARK: Turkey-Lira label history (F171)

    private func turkishLira(on date: String, rate: String, mappings: [String: String] = [:]) async throws -> FXTable {
        let transport = FXScriptedTransport { _ in Self.body([("Turkey-Lira", date, rate)]) }
        let parts = date.split(separator: "-").compactMap { Int($0) }
        let day = try fxDay(parts[0], parts[1], parts[2])
        return try await snapshotClient(transport, mappings: mappings)
            .fetch(FXQuery(source: .treasury, period: .date(day)))
    }

    @Test func turkeyLiraBeforeTheRedenominationIsUnmapped() async throws {
        let table = try await turkishLira(on: "2003-12-31", rate: "1420000.0")
        #expect(table.observations.isEmpty)
        let entry = try #require(table.unmapped.first)
        #expect(entry.identifier == "Turkey-Lira")
        #expect(entry.value == (try ExactDecimal("1420000.0")))
        #expect(entry.date == (try fxDay(2003, 12, 31)))
    }

    @Test(arguments: [("2015-01-01", "2.3"), ("2026-09-30", "2.6")])
    func turkeyLiraFromTheNewLiraMapsToTRY(_ date: String, _ rate: String) async throws {
        let table = try await turkishLira(on: date, rate: rate)
        let row = try #require(table.observations.first)
        #expect(row.quote.quote == "TRY")
        #expect(row.quote.value == (try ExactDecimal(rate)))
        #expect(table.unmapped.isEmpty)
    }

    @Test func turkeyLiraOnTheLastDayOf2014IsUnmapped() async throws {
        let table = try await turkishLira(on: "2014-12-31", rate: "2.3")
        #expect(table.observations.isEmpty)
        #expect(table.unmapped.map(\.identifier) == ["Turkey-Lira"])
    }

    @Test func aCallerMappingAppliesToEveryDate() async throws {
        let table = try await turkishLira(on: "2003-12-31", rate: "1420000.0", mappings: ["Turkey-Lira": "TRY"])
        #expect(table.observations.map(\.quote.quote) == ["TRY"])
    }

    // MARK: Unmapped rows with a bad rate (F207)

    @Test(arguments: [("0.0" as String?), "bad", nil])
    func unmappedRowWithAnUnusableRateStaysEvidence(_ rate: String?) async throws {
        let transport = FXScriptedTransport { _ in
            Self.body([("Euro Zone-Euro", "2019-09-30", "0.9"), ("Zimbabwe-Dollar", "2019-09-30", rate)])
        }
        let table = try await snapshotClient(transport).fetch(FXQuery(source: .treasury))
        #expect(table.observations.map(\.quote.quote) == ["EUR"])
        let entry = try #require(table.unmapped.first)
        #expect(entry.identifier == "Zimbabwe-Dollar")
        #expect(entry.value == nil)
        #expect(entry.date == (try fxDay(2019, 9, 30)))
    }

    @Test(arguments: [("0" as String?), "bad", nil])
    func mappedRowWithAnUnusableRateStillFails(_ rate: String?) async throws {
        let transport = FXScriptedTransport { _ in Self.body([("Euro Zone-Euro", "2026-09-30", rate)]) }
        await #expect(throws: FXError.invalidResponse) {
            try await self.snapshotClient(transport).fetch(FXQuery(source: .treasury))
        }
    }

    // MARK: Discovery size (F183)

    @Test func discoveryAsksForOneRowAndPagesAskForTheFullSize() async throws {
        let transport = FXScriptedTransport { _ in Self.json([("Euro Zone-Euro", "2026-09-30")]) }
        _ = try await fxClient(.treasury, transport: transport).fetch(FXQuery(source: .treasury))
        let requests = await transport.recorded()
        #expect(requests.map { $0.parameter("page[size]") } == ["1", "1000"])
    }
}
