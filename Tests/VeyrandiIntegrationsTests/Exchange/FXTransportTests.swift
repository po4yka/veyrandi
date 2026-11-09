import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiIntegrations

struct FXTransportTests {
    private func transport(limit: Int = 1_000) throws -> SecureURLSessionTransport {
        SecureURLSessionTransport(
            limits: try SecureTransportLimits(maximumBytes: limit), configuration: FXStubProtocol.configuration())
    }

    private func okScript(_ body: Data) -> FXStubProtocol.Script {
        { loader in
            loader.respond(status: 200, headers: ["Content-Length": String(body.count)])
            loader.send(body)
            loader.finish()
        }
    }

    @Test(arguments: ["http://%@/rates", "https://user:secret@%@/rates", "https://%@:8443/rates"])
    func unsafeURLsAreRejectedBeforeAnyRequest(_ template: String) async throws {
        let host = FXStubProtocol.register(okScript(Data("x".utf8)))
        let url = try #require(URL(string: String(format: template, host)))
        await #expect(throws: SecureHTTPError.invalidRequest) {
            try await transport().send(SecureHTTPRequest(url: url))
        }
        #expect(FXStubProtocol.requestCount(host: host) == 0)
    }

    @Test func httpsRequestReturnsStatusBodyAndLowercasedHeaders() async throws {
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200, headers: ["Content-Length": "2", "X-Rate": "1"])
            loader.send(Data("ok".utf8))
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        let response = try await transport().send(SecureHTTPRequest(url: url, headers: ["apikey": "synthetic-token"]))
        #expect(response.status == 200)
        #expect(response.data == Data("ok".utf8))
        #expect(response.headers["x-rate"] == "1")
        let sent = try #require(FXStubProtocol.loaders(host: host).first)
        #expect(sent.request.value(forHTTPHeaderField: "apikey") == "synthetic-token")
    }

    @Test func redirectIsReturnedAsStatusAndNeverFollowed() async throws {
        let target = FXStubProtocol.register(okScript(Data("target".utf8)))
        let targetURL = try #require(URL(string: "https://\(target)/leak"))
        let source = FXStubProtocol.register { loader in
            loader.redirect(to: targetURL)
            loader.respond(status: 302, headers: ["Location": targetURL.absoluteString])
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(source)/rates"))
        let response = try await transport().send(SecureHTTPRequest(url: url))
        #expect(response.status == 302)
        #expect(response.data.isEmpty)
        #expect(FXStubProtocol.requestCount(host: target) == 0)
    }

    @Test func declaredLengthOverTheLimitFailsBeforeTheBody() async throws {
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200, headers: ["Content-Length": "5000"])
            loader.send(Data(count: 100))
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        await #expect(throws: SecureHTTPError.responseTooLarge) {
            try await transport().send(SecureHTTPRequest(url: url))
        }
    }

    @Test func undeclaredBodyPastTheLimitFails() async throws {
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            for _ in 0..<4 { loader.send(Data(count: 400)) }
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        await #expect(throws: SecureHTTPError.responseTooLarge) {
            try await transport().send(SecureHTTPRequest(url: url))
        }
    }

    @Test func bodyAtExactlyTheLimitSucceeds() async throws {
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            for _ in 0..<2 { loader.send(Data(count: 500)) }
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        let response = try await transport().send(SecureHTTPRequest(url: url))
        #expect(response.data.count == 1_000)
    }

    @Test func cancelledTaskThrowsCancellationAndStopsTheRequest() async throws {
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            loader.send(Data(count: 10))
            while !loader.isStopped { Thread.sleep(forTimeInterval: 0.005) }
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        let transport = try transport()
        let operation = Task { try await transport.send(SecureHTTPRequest(url: url)) }
        while FXStubProtocol.loaders(host: host).first?.chunksSent != 1 { try await Task.sleep(for: .milliseconds(5)) }
        operation.cancel()
        await #expect(throws: CancellationError.self) { try await operation.value }
        let loader = try #require(FXStubProtocol.loaders(host: host).first)
        while !loader.isStopped { try await Task.sleep(for: .milliseconds(5)) }
    }

    @Test func cancellationBeforeStartResumesTheContinuationAtStart() async throws {
        let collector = SecureBodyCollector(maximumBytes: 1_000)
        collector.cancel()
        await #expect(throws: CancellationError.self) {
            try await withCheckedThrowingContinuation { collector.start($0) }
        }
    }

    @Test func completionBeforeStartIsDeliveredAtStart() async throws {
        let collector = SecureBodyCollector(maximumBytes: 1_000)
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let task = session.dataTask(with: try #require(URL(string: "https://example.invalid/rates")))
        collector.urlSession(session, task: task, didCompleteWithError: URLError(.cancelled))
        await #expect(throws: CancellationError.self) {
            try await withCheckedThrowingContinuation { collector.start($0) }
        }
    }

    @Test(.timeLimit(.minutes(1))) func completionWithoutHTTPResponseBeforeStartFailsAsInvalidResponse() async throws {
        let collector = SecureBodyCollector(maximumBytes: 1_000)
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let task = session.dataTask(with: try #require(URL(string: "https://example.invalid/rates")))
        collector.urlSession(session, task: task, didCompleteWithError: nil)
        await #expect(throws: SecureHTTPError.invalidResponse) {
            try await withCheckedThrowingContinuation { collector.start($0) }
        }
    }

    @Test func immediateCancellationNeverHangs() async throws {
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            while !loader.isStopped { Thread.sleep(forTimeInterval: 0.005) }
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        let transport = try transport()
        for _ in 0..<50 {
            let operation = Task { try await transport.send(SecureHTTPRequest(url: url)) }
            await Task.yield()
            operation.cancel()
            await #expect(throws: CancellationError.self) { try await operation.value }
        }
    }

    @Test func standardLimitHasOneSource() throws {
        #expect(FXResponseLimit.standard == SecureTransportLimits.standardMaximumBytes)
        #expect(try SecureTransportLimits().maximumBytes == SecureTransportLimits.standardMaximumBytes)
    }

    @Test func largeBodyInChunksIsReturnedWhole() async throws {
        let chunk = Data(count: 65_536)
        let chunks = 46
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            for _ in 0..<chunks { loader.send(chunk) }
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        let transport = try transport(limit: 4_000_000)
        let response = try await transport.send(SecureHTTPRequest(url: url))
        #expect(response.data.count == chunk.count * chunks)
    }

    @Test func eachChunkIsReportedAsItArrives() async throws {
        let parts = ["data: one\n\n", "data: two\n\n", "data: three\n\n"].map { Data($0.utf8) }
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            for part in parts { loader.send(part) }
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/stream"))
        let seen = ChunkLog()
        let response = try await transport().send(SecureHTTPRequest(url: url)) { seen.add($0) }
        #expect(seen.joined == parts.reduce(Data(), +), "The chunks add up to the body, in order.")
        #expect(response.data == parts.reduce(Data(), +), "The response still holds the whole body.")
    }

    @Test func hugeBodyInChunksIsReturnedQuickly() async throws {
        let chunk = Data(count: 65_536)
        let chunks = 366
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            for _ in 0..<chunks { loader.send(chunk) }
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        let transport = try transport(limit: 32_000_000)
        // Machine load only adds time, so the fastest attempt measures the transport.
        // A byte-at-a-time read of this body stays over the limit on every attempt.
        let limit = Duration.seconds(1)
        let clock = ContinuousClock()
        var fastest = Duration.seconds(3_600)
        for _ in 0..<5 where fastest >= limit {
            let started = clock.now
            let response = try await transport.send(SecureHTTPRequest(url: url))
            fastest = min(fastest, clock.now - started)
            #expect(response.data.count == chunk.count * chunks)
        }
        #expect(fastest < limit)
    }

    @Test func releasedTransportInvalidatesItsSession() async throws {
        let invalidated = FXFlag()
        var transport: SecureURLSessionTransport? = SecureURLSessionTransport(
            limits: try SecureTransportLimits(maximumBytes: 1_000), configuration: FXStubProtocol.configuration(),
            onInvalidate: { invalidated.raise() })
        #expect(transport != nil)
        transport = nil
        let deadline = ContinuousClock.now + .seconds(5)
        while !invalidated.isRaised, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(5)) }
        #expect(invalidated.isRaised)
    }

    @Test func allProvidersShareOneTransportPerLimit() throws {
        let clients = try FXLiveProviders.all(options: FXProviderOptions())
        let transports = clients.map { ObjectIdentifier($0.dependencies.transport as AnyObject) }
        #expect(Set(transports).count == 2)
        let ecb = try #require(clients.first { $0.source == .ecb })
        let others = clients.filter { $0.source != .ecb }
        #expect(
            others.allSatisfy {
                ObjectIdentifier($0.dependencies.transport as AnyObject)
                    != ObjectIdentifier(ecb.dependencies.transport as AnyObject)
            })
    }

    @Test func overflowStopsTheRequestAfterTheLimit() async throws {
        let chunk = Data(count: 65_536)
        let host = FXStubProtocol.register { loader in
            loader.respond(status: 200)
            for _ in 0..<200 {
                loader.send(chunk)
                Thread.sleep(forTimeInterval: 0.002)
                if loader.isStopped { return }
            }
            loader.finish()
        }
        let url = try #require(URL(string: "https://\(host)/rates"))
        await #expect(throws: SecureHTTPError.responseTooLarge) {
            try await transport(limit: 200_000).send(SecureHTTPRequest(url: url))
        }
        let loader = try #require(FXStubProtocol.loaders(host: host).first)
        while !loader.isStopped { try await Task.sleep(for: .milliseconds(5)) }
        #expect(loader.chunksSent < 100)
    }
}

/// The chunks that a transport reported, in order.
private final class ChunkLog: @unchecked Sendable {
    private let lock = NSLock()
    private var chunks: [Data] = []
    func add(_ chunk: Data) { lock.withLock { chunks.append(chunk) } }
    var joined: Data { lock.withLock { chunks.reduce(Data(), +) } }
}
