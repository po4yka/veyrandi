import Foundation
import Testing
import VeyrandiApplication
import VeyrandiIntegrations

private actor MortalityTransport: SecureHTTPTransport {
    let response: SecureHTTPResponse
    private(set) var requests: [SecureHTTPRequest] = []
    init(status: Int) { response = .init(status: status, data: Data("{}".utf8)) }
    func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse {
        requests.append(request)
        return response
    }
}

struct NativeEurostatMortalityTests {
    @Test func requestUsesOnlyTheFixedURLAndReturnsTheBody() async throws {
        let transport = MortalityTransport(status: 200)
        let data = try await NativeEurostatMortality(transport: transport).latest()
        #expect(data == Data("{}".utf8))
        let requests = await transport.requests
        #expect(requests.map(\.url) == [NativeEurostatRelease.request])
    }

    @Test func statusOtherThan200Fails() async {
        let reader = NativeEurostatMortality(transport: MortalityTransport(status: 503))
        await #expect(throws: NativeStatisticsError.unavailable) { try await reader.latest() }
    }
}
