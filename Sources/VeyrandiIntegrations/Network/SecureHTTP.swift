public import Foundation

/// Transport failures. A caller maps them to its own errors; no case carries a URL, a header, or a body.
public enum SecureHTTPError: Error, Equatable, Sendable {
    case invalidRequest, transport, timedOut, offline, responseTooLarge, invalidResponse
}

/// The URL, headers, and body can hold a key or private text, so every textual and reflected form shows only the
/// method and the host.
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
    /// The same send; `received` gets each chunk of the body as it arrives, within the same limits. The
    /// response still holds the whole body.
    func send(
        _ request: SecureHTTPRequest, received: @escaping @Sendable (Data) -> Void
    ) async throws -> SecureHTTPResponse
}

extension SecureHTTPTransport {
    /// A transport without chunks delivers the whole body as one chunk.
    public func send(
        _ request: SecureHTTPRequest, received: @escaping @Sendable (Data) -> Void
    ) async throws -> SecureHTTPResponse {
        let response = try await send(request)
        received(response.data)
        return response
    }
}

public struct SecureTransportLimits: Sendable {
    /// The usual response size limit. `FXResponseLimit.standard` reads this value.
    public static let standardMaximumBytes = 4_000_000
    /// The largest limit that any client may set.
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

    public convenience init(limits: SecureTransportLimits) {
        self.init(limits: limits, configuration: .ephemeral)
    }

    /// Tests inject a configuration whose `protocolClasses` serve the responses and a callback that reports the
    /// invalidation of the session.
    init(
        limits: SecureTransportLimits, configuration config: URLSessionConfiguration,
        onInvalidate: (@Sendable () -> Void)? = nil
    ) {
        self.limits = limits
        config.timeoutIntervalForRequest = limits.timeout
        config.timeoutIntervalForResource = limits.timeout
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCache = nil
        session = URLSession(
            configuration: config, delegate: SecureSessionDelegate(onInvalidate: onInvalidate), delegateQueue: nil)
    }

    /// A session retains its delegate until it is invalidated, so release both with the transport.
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

/// Reads one response in chunks and cancels the task as soon as the declared or the received size passes the
/// limit. Redirects are refused, so a 3xx response is returned as it is. The delegate methods of one task run
/// one at a time on the session queue. The outcome can arrive before or after `start`, and `cancel` can run on
/// any thread, so the lock guards a small state machine: the first outcome wins, and `start` delivers an outcome
/// that arrived earlier.
final class SecureBodyCollector: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private enum State {
        case idle
        case waiting(CheckedContinuation<SecureHTTPResponse, any Error>)
        case finished(Result<SecureHTTPResponse, any Error>)
    }

    private let maximumBytes: Int
    private let lock = NSLock()
    private var state = State.idle
    private var response: HTTPURLResponse?
    private var body = Data()
    private var failure: SecureHTTPError?

    /// Gets each accepted chunk of the body, on the session queue.
    private let received: (@Sendable (Data) -> Void)?

    init(maximumBytes: Int, received: (@Sendable (Data) -> Void)? = nil) {
        self.maximumBytes = maximumBytes; self.received = received
    }

    func start(_ continuation: CheckedContinuation<SecureHTTPResponse, any Error>) {
        lock.lock()
        switch state {
        case .idle:
            state = .waiting(continuation)
            lock.unlock()
        case .finished(let result):
            lock.unlock()
            continuation.resume(with: result)
        case .waiting:
            lock.unlock()
            preconditionFailure("SecureBodyCollector.start ran twice")
        }
    }

    func cancel() { finish(.failure(CancellationError())) }

    private func finish(_ result: Result<SecureHTTPResponse, any Error>) {
        lock.lock()
        let waiting: CheckedContinuation<SecureHTTPResponse, any Error>?
        switch state {
        case .idle:
            state = .finished(result)
            waiting = nil
        case .waiting(let continuation):
            state = .finished(result)
            waiting = continuation
        case .finished:
            waiting = nil
        }
        lock.unlock()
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
            failure = .invalidResponse; completionHandler(.cancel); return
        }
        guard response.expectedContentLength <= Int64(maximumBytes) else {
            failure = .responseTooLarge; completionHandler(.cancel); return
        }
        self.response = response
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard failure == nil else { return }
        guard body.count + data.count <= maximumBytes else {
            failure = .responseTooLarge; dataTask.cancel(); return
        }
        body.append(data)
        received?(data)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        if let failure {
            finish(.failure(failure))
        } else if let error {
            switch (error as? URLError)?.code {
            case .cancelled: finish(.failure(CancellationError()))
            case .timedOut: finish(.failure(SecureHTTPError.timedOut))
            // Offline means that nothing was sent. A connection lost on the way may have delivered the request.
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

/// Reports the invalidation of the session.
private final class SecureSessionDelegate: NSObject, URLSessionDelegate, Sendable {
    private let onInvalidate: (@Sendable () -> Void)?
    init(onInvalidate: (@Sendable () -> Void)?) { self.onInvalidate = onInvalidate }
    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?) { onInvalidate?() }
}
