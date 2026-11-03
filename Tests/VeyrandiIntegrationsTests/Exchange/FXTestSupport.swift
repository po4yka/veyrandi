import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// Answers each request from a closure and records every request in order.
actor FXScriptedTransport: SecureHTTPTransport {
    private let respond: @Sendable (SecureHTTPRequest) -> SecureHTTPResponse
    private var requests: [SecureHTTPRequest] = []
    init(_ respond: @escaping @Sendable (SecureHTTPRequest) -> SecureHTTPResponse) { self.respond = respond }
    func send(_ request: SecureHTTPRequest) -> SecureHTTPResponse {
        requests.append(request)
        return respond(request)
    }
    func recorded() -> [SecureHTTPRequest] { requests }
}

extension SecureHTTPRequest {
    /// Reads a decoded query item, or nil when the request has none with this name.
    func parameter(_ name: String) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == name }?.value
    }
}

enum FXTestClock {
    /// 2026-10-03T00:00:00Z
    static let october3 = Date(timeIntervalSince1970: 1_790_985_600)
    /// 2026-10-04T00:00:00Z
    static let october4 = Date(timeIntervalSince1970: 1_791_072_000)
}

func fxDay(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
    try FinancialDate(year: year, month: month, day: day)
}

func fxClient(
    _ source: FXSource, transport: any SecureHTTPTransport, now: Date = FXTestClock.october4,
    maximumRequests: Int = 32
) throws -> FXProviderClient {
    FXProviderClient(
        source: source,
        dependencies: FXDependencies(transport: transport, credentials: FXFixtureCredential(), now: { now }),
        options: try FXProviderOptions(maximumRequests: maximumRequests))
}

func fxRange(_ start: FinancialDate, _ end: FinancialDate) throws -> FXPeriod {
    .range(try FinancialDateRange(start: start, end: end))
}
