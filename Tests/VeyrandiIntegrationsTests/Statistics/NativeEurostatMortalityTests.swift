import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiIntegrations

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
        let data = try await NativeEurostatMortality(transport: transport).response()
        #expect(data == Data("{}".utf8))
        let requests = await transport.requests
        #expect(requests.map(\.url) == [NativeEurostatMortality.request])
    }

    @Test func malformedSuccessCannotReachTheModel() async throws {
        let reader = NativeEurostatMortality(transport: MortalityTransport(status: 200))
        let date = try FinancialDate(year: 2027, month: 4, day: 2)
        await #expect(throws: DecodingError.self) { try await reader.latest(on: date) }
    }

    @Test func statusOtherThan200Fails() async {
        let reader = NativeEurostatMortality(transport: MortalityTransport(status: 503))
        await #expect(throws: NativeStatisticsError.unavailable) { try await reader.response() }
    }
}
