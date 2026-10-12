public import Foundation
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
    static let standard = FXTransportLimits.standardMaximumBytes
    static let ecb = 32_000_000
    static func bytes(for source: FXSource) -> Int { source == .ecb ? ecb : standard }
}

public struct FXTransportLimits: Sendable {
    /// The size limit of every source except ECB. `FXResponseLimit.standard` reads this value.
    public static let standardMaximumBytes = 4_000_000
    public let maximumBytes: Int
    public let timeout: TimeInterval
    public init(maximumBytes: Int = FXTransportLimits.standardMaximumBytes, timeout: TimeInterval = 30) throws {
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

    /// Tests inject a configuration whose `protocolClasses` serve the responses and a callback that reports the
    /// invalidation of the session.
    init(
        limits: FXTransportLimits, configuration config: URLSessionConfiguration,
        onInvalidate: (@Sendable () -> Void)? = nil
    ) {
        self.limits = limits
        config.timeoutIntervalForRequest = limits.timeout
        config.timeoutIntervalForResource = limits.timeout
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCache = nil
        session = URLSession(
            configuration: config, delegate: FXSessionDelegate(onInvalidate: onInvalidate), delegateQueue: nil)
    }

    /// A session retains its delegate until it is invalidated, so release both with the transport.
    deinit { session.finishTasksAndInvalidate() }

    public func send(_ request: FXHTTPRequest) async throws -> FXHTTPResponse {
        guard request.url.scheme == "https", request.url.user == nil, request.url.password == nil,
            request.url.port == nil
        else { throw FXError.invalidRequest }
        try Task.checkCancellation()
        var native = URLRequest(url: request.url)
        native.allHTTPHeaderFields = request.headers
        let task = session.dataTask(with: native)
        let collector = FXBodyCollector(maximumBytes: limits.maximumBytes)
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
final class FXBodyCollector: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private enum State {
        case idle
        case waiting(CheckedContinuation<FXHTTPResponse, any Error>)
        case finished(Result<FXHTTPResponse, any Error>)
    }

    private let maximumBytes: Int
    private let lock = NSLock()
    private var state = State.idle
    private var response: HTTPURLResponse?
    private var body = Data()
    private var failure: FXError?

    init(maximumBytes: Int) { self.maximumBytes = maximumBytes }

    func start(_ continuation: CheckedContinuation<FXHTTPResponse, any Error>) {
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
            preconditionFailure("FXBodyCollector.start ran twice")
        }
    }

    func cancel() { finish(.failure(CancellationError())) }

    private func finish(_ result: Result<FXHTTPResponse, any Error>) {
        lock.lock()
        let waiting: CheckedContinuation<FXHTTPResponse, any Error>?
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
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        if let failure {
            finish(.failure(failure))
        } else if let error {
            let cancelled = (error as? URLError)?.code == .cancelled
            finish(.failure(cancelled ? CancellationError() : FXError.transport))
        } else if let response {
            let headers = response.allHeaderFields.reduce(into: [String: String]()) { result, item in
                if let key = item.key as? String, let value = item.value as? String { result[key.lowercased()] = value }
            }
            finish(.success(FXHTTPResponse(status: response.statusCode, data: body, headers: headers)))
        } else {
            finish(.failure(FXError.invalidResponse))
        }
    }
}

/// Reports the invalidation of the session.
private final class FXSessionDelegate: NSObject, URLSessionDelegate, Sendable {
    private let onInvalidate: (@Sendable () -> Void)?
    init(onInvalidate: (@Sendable () -> Void)?) { self.onInvalidate = onInvalidate }
    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?) { onInvalidate?() }
}
