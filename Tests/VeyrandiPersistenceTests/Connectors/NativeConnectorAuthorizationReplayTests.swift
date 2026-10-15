import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorAuthorizationReplayTests {
    @Test func unknownAuthorizationAndBindingRetryUseOriginalReceiptsWithoutAnotherAdapterCall() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try CountingConnectorAdapter()
        let registry = try NativeConnectorRegistry(adapters: [adapter])
        let initialHost = NativeConnectorHost(registry: registry, store: fixture.store)
        let pending = try await fixture.prepare(host: initialHost)
        let operation = UUID()
        let failingStore = try fixture.reopen(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw ConnectorTestError.acknowledgement }
        })
        let failingHost = NativeConnectorHost(registry: registry, store: failingStore)
        let callback = NativeSourceAuthorizationCallback(
            attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback)
        await #expect(throws: ConnectorTestError.acknowledgement) {
            try await failingHost.finishAuthorization(
                pending: pending, callback: callback, operationID: operation)
        }
        let reopenedHost = NativeConnectorHost(registry: registry, store: try fixture.reopen())
        let accepted = try await reopenedHost.finishAuthorization(
            pending: pending, callback: callback, operationID: operation)
        #expect(await adapter.calls == 1)
        let bindingOperation = UUID()
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)
        await #expect(throws: ConnectorTestError.acknowledgement) {
            try await failingHost.bind(
                authorized: accepted, choice: .init(externalAccountID: "external-one", unit: unit),
                source: fixture.source, operationID: bindingOperation)
        }
        let bound = try await reopenedHost.bind(
            authorized: accepted, choice: .init(externalAccountID: "external-one", unit: unit),
            source: fixture.source, operationID: bindingOperation)
        #expect(bound.connection.bindings.count == 1)
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [bound.connection])
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }
}
actor CountingConnectorAdapter: NativeSourceAdapter {
    nonisolated let manifest: NativeConnectorManifest
    private(set) var calls = 0
    init() throws { manifest = try ConnectorTestAdapter(id: "one").manifest }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        calls += 1
        return try await ConnectorTestAdapter(id: "one").authorizeRead(request: request, callback: callback)
    }
}
