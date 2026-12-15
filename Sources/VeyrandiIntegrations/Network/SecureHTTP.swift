public import Foundation
import Synchronization

public enum SecureHTTPError: Error, Equatable, Sendable {
    case invalidRequest, transport, timedOut, offline, responseTooLarge, invalidResponse
}

public struct SecureHTTPRequest: Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public enum Method: String, Sendable { case get = "GET", post = "POST" }
    public let method: Method
    public let url: URL
    public let headers: [String: String]
    public let body: Data?
    public init(method: Method = .get, url: URL, headers: [String: String] = [:], body: Data? = nil) {
        self.method = method; self.url = url; self.headers = headers; self.body = body
    }
    public var description: String { "SecureHTTPRequest(\(method.rawValue) host: \(url.host ?? ""))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: [], displayStyle: .struct) }
}

public struct SecureHTTPResponse: Sendable {
    public let status: Int
    public let data: Data
    public let headers: [String: String]
    public init(status: Int, data: Data, headers: [String: String] = [:]) {
        self.status = status; self.data = data; self.headers = headers
    }
}

public protocol SecureHTTPTransport: Sendable {
    func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse
    func send(
        _ request: SecureHTTPRequest, received: @escaping @Sendable (Data) -> Void
    ) async throws -> SecureHTTPResponse
}

extension SecureHTTPTransport {
    public func send(
        _ request: SecureHTTPRequest, received: @escaping @Sendable (Data) -> Void
    ) async throws -> SecureHTTPResponse {
        let response = try await send(request)
        if (200..<300).contains(response.status) { received(response.data) }
        return response
    }
}

public struct SecureTransportLimits: Sendable {
    public static let standardMaximumBytes = 4_000_000
    public static let largestMaximumBytes = 32_000_000
    public let maximumBytes: Int
    public let timeout: TimeInterval
    public init(maximumBytes: Int = SecureTransportLimits.standardMaximumBytes, timeout: TimeInterval = 30) throws {
        guard (1...Self.largestMaximumBytes).contains(maximumBytes), timeout.isFinite, (1...120).contains(timeout)
        else {
            throw SecureHTTPError.invalidRequest
        }
        self.maximumBytes = maximumBytes; self.timeout = timeout
    }
}

public final class SecureURLSessionTransport: SecureHTTPTransport, Sendable {
    private let session: URLSession
    private let limits: SecureTransportLimits
    private let deadline: IntegrationDeadline

    public convenience init(limits: SecureTransportLimits) {
        self.init(limits: limits, configuration: .ephemeral, deadline: .after(.seconds(limits.timeout)))
    }

    init(
        limits: SecureTransportLimits, configuration config: URLSessionConfiguration, deadline: IntegrationDeadline,
        onInvalidate: (@Sendable () -> Void)? = nil
    ) {
        self.limits = limits
        self.deadline = deadline
        config.timeoutIntervalForRequest = .infinity
        config.timeoutIntervalForResource = .infinity
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCache = nil
        session = URLSession(
            configuration: config, delegate: SecureSessionDelegate(onInvalidate: onInvalidate), delegateQueue: nil)
    }

    deinit { session.finishTasksAndInvalidate() }

    public func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse {
        try await send(request, chunks: nil)
    }

    public func send(
        _ request: SecureHTTPRequest, received: @escaping @Sendable (Data) -> Void
    ) async throws -> SecureHTTPResponse {
        try await send(request, chunks: received)
    }

    private func send(
        _ request: SecureHTTPRequest, chunks: (@Sendable (Data) -> Void)?
    ) async throws -> SecureHTTPResponse {
        guard request.url.scheme == "https", request.url.user == nil, request.url.password == nil,
            request.url.port == nil
        else { throw SecureHTTPError.invalidRequest }
        try Task.checkCancellation()
        var native = URLRequest(url: request.url)
        native.httpMethod = request.method.rawValue
        native.allHTTPHeaderFields = request.headers
        native.httpBody = request.body
        let task = session.dataTask(with: native)
        let collector = SecureBodyCollector(maximumBytes: limits.maximumBytes, received: chunks)
        task.delegate = collector
        let cancelDeadline = deadline.schedule {
            collector.timeOut()
            task.cancel()
        }
        defer { cancelDeadline() }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                collector.start(continuation)
                task.resume()
            }
        } onCancel: {
            collector.cancel()
            task.cancel()
        }
    }
}

final class SecureBodyCollector: NSObject, URLSessionDataDelegate, Sendable {
    private enum State {
        case idle
        case waiting(CheckedContinuation<SecureHTTPResponse, any Error>)
        case finished(Result<SecureHTTPResponse, any Error>)
    }

    private struct Progress {
        var state = State.idle
        var response: HTTPURLResponse?
        var body = Data()
        var failure: SecureHTTPError?
    }

    private let maximumBytes: Int
    private let progress = Mutex(Progress())
    private let received: (@Sendable (Data) -> Void)?

    init(maximumBytes: Int, received: (@Sendable (Data) -> Void)? = nil) {
        self.maximumBytes = maximumBytes; self.received = received
    }

    func start(_ continuation: CheckedContinuation<SecureHTTPResponse, any Error>) {
        let finished = progress.withLock { progress -> Result<SecureHTTPResponse, any Error>? in
            switch progress.state {
            case .idle:
                progress.state = .waiting(continuation)
                return nil
            case .finished(let result):
                return result
            case .waiting:
                preconditionFailure("SecureBodyCollector.start ran twice")
            }
        }
        if let finished { continuation.resume(with: finished) }
    }

    func cancel() { finish(.failure(CancellationError())) }

    func timeOut() { finish(.failure(SecureHTTPError.timedOut)) }

    private func finish(_ result: Result<SecureHTTPResponse, any Error>) {
        let waiting = progress.withLock { progress -> CheckedContinuation<SecureHTTPResponse, any Error>? in
            switch progress.state {
            case .idle:
                progress.state = .finished(result)
                return nil
            case .waiting(let continuation):
                progress.state = .finished(result)
                return continuation
            case .finished:
                return nil
            }
        }
        waiting?.resume(with: result)
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }

    func urlSession(
        _ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let response = response as? HTTPURLResponse else {
            progress.withLock { $0.failure = .invalidResponse }; completionHandler(.cancel); return
        }
        guard response.expectedContentLength <= Int64(maximumBytes) else {
            progress.withLock { $0.failure = .responseTooLarge }; completionHandler(.cancel); return
        }
        progress.withLock { $0.response = response }
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        let stream = progress.withLock { progress -> Bool? in
            guard progress.failure == nil else { return nil }
            guard progress.body.count + data.count <= maximumBytes else {
                progress.failure = .responseTooLarge
                return nil
            }
            progress.body.append(data)
            return progress.response.map { (200..<300).contains($0.statusCode) } ?? false
        }
        guard let stream else { dataTask.cancel(); return }
        if stream { received?(data) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        let (failure, response, body) = progress.withLock { ($0.failure, $0.response, $0.body) }
        if let failure {
            finish(.failure(failure))
        } else if let error {
            switch (error as? URLError)?.code {
            case .cancelled: finish(.failure(CancellationError()))
            case .timedOut: finish(.failure(SecureHTTPError.timedOut))
            case .notConnectedToInternet, .dataNotAllowed:
                finish(.failure(SecureHTTPError.offline))
            default: finish(.failure(SecureHTTPError.transport))
            }
        } else if let response {
            let headers = response.allHeaderFields.reduce(into: [String: String]()) { result, item in
                if let key = item.key as? String, let value = item.value as? String { result[key.lowercased()] = value }
            }
            finish(.success(SecureHTTPResponse(status: response.statusCode, data: body, headers: headers)))
        } else {
            finish(.failure(SecureHTTPError.invalidResponse))
        }
    }
}

private final class SecureSessionDelegate: NSObject, URLSessionDelegate, Sendable {
    private let onInvalidate: (@Sendable () -> Void)?
    init(onInvalidate: (@Sendable () -> Void)?) { self.onInvalidate = onInvalidate }
    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?) { onInvalidate?() }
}
