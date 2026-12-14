import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorLateCallbackTests {
    @Test func cancellationDuringAdapterAwaitRejectsOriginalCompletion() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try SuspendedConnectorAdapter()
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let completion = Task {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(
                    attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
                operationID: UUID())
        }
        await adapter.waitForRequest()
        let cancelled = try await host.cancel(pending: pending, source: fixture.source, operationID: UUID())
        await adapter.release()
        await #expect(throws: DomainValidationError.conflict) { try await completion.value }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [cancelled.connection])
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }
    @Test func financialGenerationChangeDuringAuthorizationCannotPublishGrant() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try SuspendedConnectorAdapter()
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let completion = Task {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(
                    attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
                operationID: UUID())
        }
        await adapter.waitForRequest()
        let current = try await fixture.ledger.commit(
            fixture.base.command(
                "later account", [.account(fixture.base.destination), .unit(fixture.base.destinationUnit)]),
            expectedBasis: fixture.source.basis, at: fixture.base.instant
        ).read
        await adapter.release()
        await #expect(throws: DomainValidationError.conflict) { try await completion.value }
        #expect(try await fixture.store.connections(expectedBasis: current.basis) == [pending.connection])
    }
}

actor SuspendedConnectorAdapter: NativeSourceAdapter {
    nonisolated let manifest: NativeConnectorManifest
    private var continuation: CheckedContinuation<Void, Never>?
    private var observer: CheckedContinuation<Void, Never>?
    private var started = false
    init() throws { manifest = try ConnectorTestAdapter(id: "one").manifest }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        await withCheckedContinuation { continuation in
            self.continuation = continuation; started = true; observer?.resume(); observer = nil
        }
        return try await ConnectorTestAdapter(id: "one").authorizeRead(request: request, callback: callback)
    }
    func waitForRequest() async {
        if started { return }
        await withCheckedContinuation { observer = $0 }
    }
    func release() { continuation?.resume(); continuation = nil }
}
