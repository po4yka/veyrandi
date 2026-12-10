public import Foundation
import VeyrandiApplication

public struct NativeEurostatMortality: Sendable {
    public static let maximumBytes = 2_000_000
    private let transport: any SecureHTTPTransport

    public init(transport: any SecureHTTPTransport) {
        self.transport = transport
    }

    public static func live() throws -> NativeEurostatMortality {
        .init(
            transport: SecureURLSessionTransport(
                limits: try SecureTransportLimits(maximumBytes: maximumBytes, timeout: 30)))
    }

    public func latest() async throws -> Data {
        guard let url = NativeEurostatRelease.request else { throw NativeStatisticsError.noChannel }
        let response: SecureHTTPResponse
        do {
            response = try await transport.send(SecureHTTPRequest(url: url, headers: ["Accept": "application/json"]))
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw NativeStatisticsError.unavailable
        }
        guard response.status == 200 else { throw NativeStatisticsError.unavailable }
        return response.data
    }
}
