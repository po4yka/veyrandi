import Foundation

@testable import VeyrandiIntegrations

/// One scripted exchange: the stub calls the script on a background queue for every request to its host.
final class FXStubLoader: @unchecked Sendable {
    private let owner: URLProtocol
    private let lock = NSLock()
    private var stopped = false
    private var sentChunks = 0
    let request: URLRequest
    init(owner: URLProtocol) { self.owner = owner; request = owner.request }

    var isStopped: Bool { lock.withLock { stopped } }
    var chunksSent: Int { lock.withLock { sentChunks } }
    func stop() { lock.withLock { stopped = true } }

    func respond(status: Int, headers: [String: String] = [:]) {
        guard let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)
        else { return }
        owner.client?.urlProtocol(owner, didReceive: response, cacheStoragePolicy: .notAllowed)
    }
    func send(_ data: Data) {
        guard !isStopped else { return }
        lock.withLock { sentChunks += 1 }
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

/// Serves scripted responses by host, so tests that run in parallel never share a script.
final class FXStubProtocol: URLProtocol, @unchecked Sendable {
    typealias Script = @Sendable (FXStubLoader) -> Void
    private static let lock = NSLock()
    nonisolated(unsafe) private static var scripts: [String: Script] = [:]
    nonisolated(unsafe) private static var hits: [String: [URL]] = [:]
    nonisolated(unsafe) private static var loaders: [String: [FXStubLoader]] = [:]
    private var loader: FXStubLoader?

    /// Registers a script under a fresh host name and returns the name.
    static func register(_ script: @escaping Script) -> String {
        let host = "stub-\(UUID().uuidString.lowercased()).test"
        lock.withLock { scripts[host] = script }
        return host
    }
    static func requestCount(host: String) -> Int { lock.withLock { hits[host]?.count ?? 0 } }
    static func loaders(host: String) -> [FXStubLoader] { lock.withLock { loaders[host] ?? [] } }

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
        let script = Self.lock.withLock {
            Self.hits[host, default: []].append(url)
            Self.loaders[host, default: []].append(loader)
            return Self.scripts[host]
        }
        guard let script else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotFindHost))
            return
        }
        DispatchQueue.global().async { script(loader) }
    }
    override func stopLoading() { loader?.stop() }
}

/// A flag that a callback on another thread raises and a test polls.
final class FXFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var raised = false
    var isRaised: Bool { lock.withLock { raised } }
    func raise() { lock.withLock { raised = true } }
}
