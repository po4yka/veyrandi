import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

/// Answers each request with one fixed response and keeps the requests.
private actor StatisticsTransport: SecureHTTPTransport {
    let response: SecureHTTPResponse
    private(set) var requests: [SecureHTTPRequest] = []
    init(_ body: String, status: Int = 200) { response = .init(status: status, data: Data(body.utf8)) }
    func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse {
        requests.append(request)
        return response
    }
}

@Suite("Native statistics offices")
struct NativeStatisticsOfficesTests {
    /// The response of the Eurostat request for Germany on 2026-11-11, without its labels and annotations.
    static let eurostat = """
        {"version":"2.0","class":"dataset","id":["freq","quant_inc","statinfo","unit","geo","time"],\
        "size":[1,9,1,1,1,1],"updated":"2026-10-23T23:00:00+0200","value":{"0":14556,"1":18789,"2":22240,\
        "3":25499,"4":28891,"5":32676,"6":37343,"7":43525,"8":54971},"dimension":{"freq":{"category":{"index":\
        {"A":0}}},"quant_inc":{"category":{"index":{"D1":0,"D2":1,"D3":2,"D4":3,"D5":4,"D6":5,"D7":6,"D8":7,\
        "D9":8}}},"statinfo":{"category":{"index":{"TC":0}}},"unit":{"category":{"index":{"EUR":0}}},"geo":\
        {"category":{"index":{"DE":0}}},"time":{"category":{"index":{"2025":0}}}}}
        """

    /// The last three years of the Geostat response of 2026-11-11.
    static func geostat(_ values: String = "485.5,562.4,630.7") -> String {
        """
        {"dataset":{"dimension":{"id":["Target","Source","Year","Area"],"size":[1,1,3,1],"Year":{"category":\
        {"index":{"17":0,"18":1,"19":2},"label":{"17":"2023","18":"2024","19":"2025"}}}},\
        "value":[\(values)]}}
        """
    }

    @Test("Eurostat: nine exact cut-offs of the chosen area, its year, and the update stamp as the release")
    func eurostatTable() async throws {
        let transport = StatisticsTransport(Self.eurostat)
        let reader = NativeStatisticsOffices(transport: transport)
        let table = try await reader.latest(.eurostat, geography: "DE")
        #expect(table.year == 2025 && table.release == "2026-10-23T23:00:00+0200")
        let cuts: [ExactDecimal] = try [
            "14556", "18789", "22240", "25499", "28891", "32676", "37343", "43525", "54971",
        ]
        .map { try ExactDecimal($0) }
        #expect(table.values == NativeStatisticalTable.Values.deciles(cuts))
        let request = try #require(await transport.requests.first)
        #expect(request.method == SecureHTTPRequest.Method.get && request.url.host == "ec.europa.eu")
        let items = URLComponents(url: request.url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(items.filter { $0.name == "geo" }.map(\.value) == ["DE"])
        // The request names the series and the area only.
        let names: Set<String> = Set(items.map { $0.name })
        #expect(names == ["format", "lang", "geo", "statinfo", "unit", "quant_inc", "lastTimePeriod"])
        // Another area in the response than the one asked for is not accepted.
        await #expect(throws: NativeStatisticsError.invalidResponse) {
            try await NativeStatisticsOffices(transport: StatisticsTransport(Self.eurostat))
                .latest(.eurostat, geography: "FR")
        }
    }

    @Test("Geostat: the latest year with a value; a missing latest value falls back to the year before")
    func geostatTable() async throws {
        let transport = StatisticsTransport(Self.geostat())
        let table = try await NativeStatisticsOffices(transport: transport).latest(.geostat, geography: "GE")
        let latest = NativeStatisticalTable.Values.monthlyAverage(try ExactDecimal("630.7"))
        #expect(table.year == 2025 && table.values == latest)
        #expect(table.release == "2025|630.7")
        let request = try #require(await transport.requests.first)
        #expect(request.method == SecureHTTPRequest.Method.post && request.url.host == "pc-axis.geostat.ge")
        let gap = try await NativeStatisticsOffices(transport: StatisticsTransport(Self.geostat("485.5,562.4,null")))
            .latest(.geostat, geography: "GE")
        let before = NativeStatisticalTable.Values.monthlyAverage(try ExactDecimal("562.4"))
        #expect(gap.year == 2024 && gap.values == before)
    }

    @Test("Rosstat has no channel, and a failed or malformed response reads as unavailable or invalid")
    func failures() async throws {
        let transport = StatisticsTransport(Self.eurostat)
        await #expect(throws: NativeStatisticsError.noChannel) {
            try await NativeStatisticsOffices(transport: transport).latest(.rosstat, geography: "RU")
        }
        #expect(await transport.requests.isEmpty)
        await #expect(throws: NativeStatisticsError.unavailable) {
            try await NativeStatisticsOffices(transport: StatisticsTransport("", status: 503))
                .latest(.eurostat, geography: "DE")
        }
        await #expect(throws: NativeStatisticsError.invalidResponse) {
            try await NativeStatisticsOffices(transport: StatisticsTransport("{}")).latest(.geostat, geography: "GE")
        }
    }
}
