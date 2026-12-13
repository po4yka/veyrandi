import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

actor FXPagedTransport: SecureHTTPTransport {
    private var index = 0
    private var requests: [SecureHTTPRequest] = []
    func send(_ request: SecureHTTPRequest) -> SecureHTTPResponse {
        requests.append(request)
        let label = index == 2 ? "Georgia-Lari" : "Euro Zone-Euro"
        index += 1
        let payload = """
            {"data":[{"country_currency_desc":"\(label)","exchange_rate":"0.9","record_date":"2026-09-30"}],
             "meta":{"total-count":2,"total-pages":2}}
            """
        return SecureHTTPResponse(status: 200, data: Data(payload.utf8))
    }
    func recorded() -> [SecureHTTPRequest] { requests }
}

struct FXTreasuryPaginationTests {
    @Test func latestSnapshotCollectsEveryPage() async throws {
        let transport = FXPagedTransport()
        let client = FXProviderClient(
            source: .treasury, dependencies: FXDependencies(transport: transport, now: Date.init),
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
