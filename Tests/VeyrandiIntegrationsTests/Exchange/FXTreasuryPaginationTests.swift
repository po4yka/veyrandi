import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

actor FXPagedTransport: FXHTTPTransport {
    private var index = 0
    private var requests: [FXHTTPRequest] = []
    func send(_ request: FXHTTPRequest) -> FXHTTPResponse {
        requests.append(request)
        let label = index == 2 ? "Georgia-Lari" : "Euro Zone-Euro"
        index += 1
        let payload = """
            {"data":[{"country_currency_desc":"\(label)","exchange_rate":"0.9","record_date":"2026-09-30"}],
             "meta":{"total-count":2,"total-pages":2}}
            """
        return FXHTTPResponse(status: 200, data: Data(payload.utf8))
    }
    func recorded() -> [FXHTTPRequest] { requests }
}

struct FXTreasuryPaginationTests {
    @Test func latestSnapshotCollectsEveryPage() async throws {
        let transport = FXPagedTransport()
        let client = FXProviderClient(
            source: .treasury, dependencies: FXDependencies(transport: transport),
            options: try FXProviderOptions())
        let table = try await client.fetch(FXQuery(source: .treasury))
        #expect(Set(table.observations.map(\.quote.quote)) == ["EUR", "GEL"])
        let requests = await transport.recorded()
        #expect(requests.count == 3)
        let filter = URLComponents(url: try #require(requests.last?.url), resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "filter" }?.value
        #expect(filter == "record_date:eq:2026-09-30")
    }
}
