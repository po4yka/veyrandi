import Foundation

final class FXStubLoader: @unchecked Sendable {
    private let owner: URLProtocol
    private let lock = NSCondition()
    private var stopped = false
    private var sentChunks = 0
    private var watchers: [(ready: (Bool, Int) -> Bool, continuation: AsyncStream<Void>.Continuation)] = []
    let request: URLRequest
    init(owner: URLProtocol) { self.owner = owner; request = owner.request }

    var isStopped: Bool { lock.withLock { stopped } }
    var chunksSent: Int { lock.withLock { sentChunks } }
    func stop() { change { stopped = true } }

    func blockUntilStopped() {
        lock.lock()
        while !stopped { lock.wait() }
        lock.unlock()
    }
    func waitUntilStopped() async { await wait { stopped, _ in stopped } }
    func waitForChunks(_ count: Int) async { await wait { _, sent in sent >= count } }

    private func wait(until ready: @escaping (Bool, Int) -> Bool) async {
        let (reached, continuation) = AsyncStream<Void>.makeStream()
        lock.withLock {
            if ready(stopped, sentChunks) { continuation.finish() } else { watchers.append((ready, continuation)) }
        }
        for await _ in reached {}
    }
    private func change(_ update: () -> Void) {
        let reached = lock.withLock {
            update()
            lock.broadcast()
            let reached = watchers.filter { $0.ready(stopped, sentChunks) }
            watchers.removeAll { $0.ready(stopped, sentChunks) }
            return reached
        }
        for watcher in reached { watcher.continuation.finish() }
    }

    func respond(status: Int, headers: [String: String] = [:]) {
        guard let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)
        else { return }
        owner.client?.urlProtocol(owner, didReceive: response, cacheStoragePolicy: .notAllowed)
    }
    func send(_ data: Data) {
        guard !isStopped else { return }
        change { sentChunks += 1 }
        owner.client?.urlProtocol(owner, didLoad: data)
    }
    func finish() {
        guard !isStopped else { return }
        owner.client?.urlProtocolDidFinishLoading(owner)
    }
    func redirect(to target: URL, status: Int = 302) {
        guard let url = request.url,
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: ["Location": target.absoluteString]
            )
        else { return }
        owner.client?.urlProtocol(owner, wasRedirectedTo: URLRequest(url: target), redirectResponse: response)
    }
}

class FXStubProtocol: URLProtocol, @unchecked Sendable {
    typealias Script = @Sendable (FXStubLoader) -> Void
    private static let lock = NSLock()
    nonisolated(unsafe) private static var scripts: [String: Script] = [:]
    nonisolated(unsafe) private static var hits: [String: [URL]] = [:]
    nonisolated(unsafe) private static var loaders: [String: [FXStubLoader]] = [:]
    private var loader: FXStubLoader?

    static func register(_ script: @escaping Script) -> String {
        let host = "stub-\(UUID().uuidString.lowercased()).test"
        lock.withLock { scripts[host] = script }
        return host
    }
    static func requestCount(host: String) -> Int { lock.withLock { hits[host]?.count ?? 0 } }
    nonisolated(unsafe) private static var loaderWatchers: [String: [AsyncStream<Void>.Continuation]] = [:]
    static func loaders(host: String) -> [FXStubLoader] { lock.withLock { loaders[host] ?? [] } }
    static func firstLoader(host: String) async -> FXStubLoader? {
        let (started, continuation) = AsyncStream<Void>.makeStream()
        lock.withLock {
            if loaders[host]?.isEmpty == false {
                continuation.finish()
            } else {
                loaderWatchers[host, default: []].append(continuation)
            }
        }
        for await _ in started {}
        return loaders(host: host).first
    }

    static func configuration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FXStubProtocol.self]
        return configuration
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let url = request.url, let host = url.host else { return }
        let loader = FXStubLoader(owner: self)
        self.loader = loader
        let (script, watchers) = Self.lock.withLock {
            Self.hits[host, default: []].append(url)
            Self.loaders[host, default: []].append(loader)
            let watchers = Self.loaderWatchers.removeValue(forKey: host) ?? []
            return (Self.scripts[host], watchers)
        }
        for watcher in watchers { watcher.finish() }
        guard let script else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotFindHost))
            return
        }
        DispatchQueue.global().async { script(loader) }
    }
    override func stopLoading() { loader?.stop() }
}

final class FXFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var raised = false
    private var watchers: [AsyncStream<Void>.Continuation] = []
    var isRaised: Bool { lock.withLock { raised } }
    func raise() {
        let pending = lock.withLock {
            raised = true
            defer { watchers = [] }
            return watchers
        }
        for watcher in pending { watcher.finish() }
    }
    func wait() async {
        let (raisedEvent, continuation) = AsyncStream<Void>.makeStream()
        lock.withLock {
            if raised { continuation.finish() } else { watchers.append(continuation) }
        }
        for await _ in raisedEvent {}
    }
}
