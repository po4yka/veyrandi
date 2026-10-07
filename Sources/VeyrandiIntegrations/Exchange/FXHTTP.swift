import Foundation
import VeyrandiCore

/// The URL and headers can hold a provider key, so every textual and reflected form shows only the host.
public struct FXHTTPRequest: Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public let url: URL
    public let headers: [String: String]
    public init(url: URL, headers: [String: String] = [:]) { self.url = url; self.headers = headers }
    public var description: String { "FXHTTPRequest(host: \(url.host ?? ""))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: [], displayStyle: .struct) }
}

public struct FXHTTPResponse: Sendable {
    public let status: Int
    public let data: Data
    public let headers: [String: String]
    public init(status: Int, data: Data, headers: [String: String] = [:]) {
        self.status = status; self.data = data; self.headers = headers
    }
}

public protocol FXHTTPTransport: Sendable {
    func send(_ request: FXHTTPRequest) async throws -> FXHTTPResponse
}

/// The single source of the response size limits that the transport, the status check and the parsers share.
enum FXResponseLimit {
    static let standard = 4_000_000
    static let ecb = 32_000_000
    static func bytes(for source: FXSource) -> Int { source == .ecb ? ecb : standard }
}

public struct FXTransportLimits: Sendable {
    public let maximumBytes: Int
    public let timeout: TimeInterval
    public init(maximumBytes: Int = 4_000_000, timeout: TimeInterval = 30) throws {
        guard (1...FXResponseLimit.ecb).contains(maximumBytes), timeout.isFinite, (1...120).contains(timeout) else {
            throw FXError.invalidRequest
        }
        self.maximumBytes = maximumBytes; self.timeout = timeout
    }
}

public final class FXURLSessionTransport: FXHTTPTransport, Sendable {
    private let session: URLSession
    private let limits: FXTransportLimits

    public convenience init(limits: FXTransportLimits) {
        self.init(limits: limits, configuration: .ephemeral)
    }

    /// Tests inject a configuration whose `protocolClasses` serve the responses.
    init(limits: FXTransportLimits, configuration config: URLSessionConfiguration) {
        self.limits = limits
        config.timeoutIntervalForRequest = limits.timeout
        config.timeoutIntervalForResource = limits.timeout
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCache = nil
        session = URLSession(configuration: config, delegate: FXNoRedirectDelegate(), delegateQueue: nil)
    }

    public func send(_ request: FXHTTPRequest) async throws -> FXHTTPResponse {
        guard request.url.scheme == "https", request.url.user == nil, request.url.password == nil,
            request.url.port == nil
        else { throw FXError.invalidRequest }
        try Task.checkCancellation()
        var native = URLRequest(url: request.url)
        native.allHTTPHeaderFields = request.headers
        do {
            let (bytes, response) = try await session.bytes(for: native)
            guard let response = response as? HTTPURLResponse else { throw FXError.invalidResponse }
            guard response.expectedContentLength <= Int64(limits.maximumBytes) else { throw FXError.responseTooLarge }
            var data = Data()
            for try await byte in bytes {
                try Task.checkCancellation()
                guard data.count < limits.maximumBytes else { throw FXError.responseTooLarge }
                data.append(byte)
            }
            let headers = response.allHeaderFields.reduce(into: [String: String]()) { result, item in
                if let key = item.key as? String, let value = item.value as? String { result[key.lowercased()] = value }
            }
            return FXHTTPResponse(status: response.statusCode, data: data, headers: headers)
        } catch {
            if error is CancellationError { throw CancellationError() }
            if let failure = error as? FXError { throw failure }
            if let failure = error as? URLError, failure.code == .cancelled { throw CancellationError() }
            throw FXError.transport
        }
    }
}

private final class FXNoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
