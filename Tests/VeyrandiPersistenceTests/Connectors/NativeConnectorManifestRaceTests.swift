import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorManifestRaceTests {
    @Test func changedBundledContractDuringAuthorizationWithholdsGrant() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try MutableConnectorTestAdapter()
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let completion = Task {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(
                    attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
                operationID: UUID())
        }
        await adapter.paused.waitForRequest()
        try adapter.changeContract()
        await adapter.paused.release()
        await #expect(throws: DomainValidationError.conflict) { try await completion.value }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [pending.connection])
    }
}
final class MutableConnectorTestAdapter: NativeSourceAdapter {
    let paused: SuspendedConnectorAdapter
    private let descriptor: Mutex<NativeConnectorManifest>
    var manifest: NativeConnectorManifest { descriptor.withLock { $0 } }
    init() throws {
        paused = try .init()
        descriptor = Mutex(try ConnectorTestAdapter(id: "one").manifest)
    }
    func changeContract() throws {
        let old = manifest
        let changed = try NativeConnectorManifest(
            identity: .init(id: old.id, revision: "2", recipient: old.recipient),
            capabilities: .init(regions: old.regions, scopes: old.scopes),
            transport: .init(origins: old.origins, callback: old.callback, authentication: old.authentication))
        descriptor.withLock { $0 = changed }
    }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        try await paused.authorizeRead(request: request, callback: callback)
    }
}
