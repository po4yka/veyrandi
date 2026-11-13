// NetworkSentinelTests.swift — fitness function, Pattern 2
//
// Enforces: "this code path never ATTEMPTS a network request" — stronger
// than "happens to succeed offline." The sentinel intercepts the requests of
// the URLSession under test, counts them, and fails them loudly (they never
// reach the network) — so a regression fails in CI instead of silently
// succeeding against a live server.
//
// Inject the sentinel through `protocolClasses` of the URLSessionConfiguration
// that the code under test uses. `URLProtocol.registerClass` reaches
// `URLSession.shared` only: a session made with a `.default` or `.ephemeral`
// configuration does not see a registered class. The test does both, so a
// path that uses `URLSession.shared` is counted too. A session that the path
// makes from its own configuration is NOT counted: find those with an API
// scan for `URLSession(` (Pattern 1). The sentinel does not cover NWConnection
// or background sessions.
//
// Adapt the marked section to drive YOUR real production path (real
// service, real composition; only storage in-memory), with the session
// configuration from `NetworkSentinelProtocol.configuration()`, then assert
// the counter stayed at zero.
//
// The counter is static and Swift Testing runs tests in parallel. `.serialized`
// keeps this suite's tests from sharing the counter at the same time; the
// counter is a Mutex because URL loading calls `canInit` on its own threads.
// Sessions of tests in OTHER suites do not use the sentinel, so they are not
// counted.

import Testing
import Foundation
import Synchronization

@Suite(.serialized)
struct NetworkSentinelTests {

    @Test func guaranteedOfflinePathIssuesNoNetworkRequests() async throws {
        NetworkSentinelProtocol.reset()
        // Covers `URLSession.shared`; the injected configuration covers the session under test.
        #expect(URLProtocol.registerClass(NetworkSentinelProtocol.self))
        defer { URLProtocol.unregisterClass(NetworkSentinelProtocol.self) }

        // ADAPT: drive the real production path end-to-end with the sentinel
        // configuration injected into the session that the path creates, e.g.
        //   let session = URLSession(configuration: NetworkSentinelProtocol.configuration())
        //   let service = DeckService(modelContainer: inMemoryContainer(), session: session)
        //   let result = await service.build(request, capability: .templateFallback)
        //   ...assert the path completed successfully first...
        try await runTheOfflineGuaranteedPath(configuration: NetworkSentinelProtocol.configuration())

        #expect(
            NetworkSentinelProtocol.interceptedRequestCount == 0,
            "the offline-guaranteed path attempted \(NetworkSentinelProtocol.interceptedRequestCount) network request(s)"
        )
    }

    // ADAPT: replace with the real path under guarantee.
    private func runTheOfflineGuaranteedPath(configuration: URLSessionConfiguration) async throws {}
}

/// Injected through `URLSessionConfiguration.protocolClasses` — intercepts,
/// counts, and fails every request of the sessions made from that
/// configuration. The contract asserted above is ZERO ATTEMPTS, not zero
/// successes.
final class NetworkSentinelProtocol: URLProtocol, @unchecked Sendable {
    // Test-only counter. URL loading calls `canInit` from its own threads,
    // so guard it with a Mutex instead of `nonisolated(unsafe)`.
    private static let count = Mutex(0)

    static var interceptedRequestCount: Int { count.withLock { $0 } }
    static func reset() { count.withLock { $0 = 0 } }

    /// An ephemeral configuration whose only protocol class is the sentinel.
    static func configuration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [NetworkSentinelProtocol.self]
        return configuration
    }

    override class func canInit(with request: URLRequest) -> Bool {
        count.withLock { $0 += 1 }
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let error = NSError(
            domain: "FitnessFunctions.NetworkSentinel",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "network access attempted on an offline-guaranteed path"]
        )
        client?.urlProtocol(self, didFailWithError: error)
    }

    override func stopLoading() {}
}
