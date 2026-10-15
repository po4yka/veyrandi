import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorClockTests {
    @Test func authorizationCannotPublishWhenGrantExpiresDuringAdapterAwait() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let clock = ConnectorTestClock(fixture.base.instant)
        let adapter = try SuspendedConnectorAdapter()
        let host = NativeConnectorHost(
            registry: try .init(adapters: [adapter]), store: fixture.store, clock: clock.read)
        let pending = try await fixture.prepare(host: host)
        let completion = Task {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
                operationID: UUID())
        }
        await adapter.waitForRequest()
        clock.advance(to: Date(timeIntervalSince1970: 9_000_000_000))
        await adapter.release()
        await #expect(throws: (any Error).self) { try await completion.value }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [pending.connection])
    }
    @Test func bindingUsesCurrentClockAfterAwaitedOriginalReceiptRead() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let clock = ConnectorTestClock(fixture.base.instant)
        let adapter = try ConnectorTestAdapter(id: "one")
        let registry = try NativeConnectorRegistry(adapters: [adapter])
        let setupHost = NativeConnectorHost(registry: registry, store: fixture.store, clock: clock.read)
        let pending = try await fixture.prepare(host: setupHost)
        let authorized = try await setupHost.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        let slow = ConnectorSlowReceiptStore(real: fixture.store)
        let host = NativeConnectorHost(registry: registry, store: slow, clock: clock.read)
        let binding = Task {
            try await host.bind(
                authorized: authorized,
                choice: .init(
                    externalAccountID: "external-one",
                    unit: .init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)),
                source: fixture.source, operationID: UUID())
        }
        await slow.waitForRead()
        clock.advance(to: try #require(authorized.connection.grant?.expiresAt))
        await slow.release()
        await #expect(throws: DomainValidationError.expired) { try await binding.value }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [authorized.connection])
    }
    @Test func actualStoreRechecksExpiryAfterBeforeSaveObserverWithoutPartialReceipt() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let clock = ConnectorTestClock(fixture.base.instant)
        let pending = try await fixture.store.accept(fixture.pendingMutation())
        let expiry = fixture.base.instant.addingTimeInterval(10)
        let grant = try SourceReadGrant(
            identity: .init(
                connectionID: pending.connection.id, connectorID: "one",
                principalID: fixture.source.basis.principal.rawValue, generation: pending.connection.generation),
            credentialHandle: UUID(), scopes: pending.connection.selectedScopes, expiresAt: expiry)
        let next = try pending.connection.replacing(
            phase: .authorized,
            read: .init(grant: grant, accounts: [.init(id: "external-one", name: "Synthetic", currencies: ["EUR"])]))
        let mutation = NativeConnectorMutation(
            operationID: UUID(), basis: fixture.source.basis,
            expectedRevision: pending.connection.revision, connection: next)
        let observed = Mutex(0)
        let store = try fixture.reopen(
            observer: { stage in
                if stage == .beforeSave { observed.withLock { $0 += 1 }; clock.advance(to: expiry) }
            }, clock: clock.read)
        await #expect(throws: DomainValidationError.expired) { try await store.accept(mutation) }
        #expect(observed.withLock { $0 } == 1)
        #expect(
            try await fixture.store.lookup(operationID: mutation.operationID, expectedBasis: fixture.source.basis)
                == nil)
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [pending.connection])
    }
    @Test func expiredGrantOriginalReceiptIsReadableWithoutRedispatchOrRenewal() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let clock = ConnectorTestClock(fixture.base.instant)
        let adapter = try CountingConnectorAdapter()
        let host = NativeConnectorHost(
            registry: try .init(adapters: [adapter]), store: fixture.store, clock: clock.read)
        let pending = try await fixture.prepare(host: host)
        let callback = NativeSourceAuthorizationCallback(
            attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback)
        let operation = UUID()
        let accepted = try await host.finishAuthorization(pending: pending, callback: callback, operationID: operation)
        let expiry = try #require(accepted.connection.grant?.expiresAt)
        clock.advance(to: expiry)
        let historical = try await host.finishAuthorization(
            pending: pending, callback: callback, operationID: operation)
        #expect(historical == accepted)
        #expect(await adapter.calls == 1)
        let lateStore = try fixture.reopen(clock: clock.read)
        #expect(try await lateStore.accept(accepted.original) == accepted)
        #expect(try await lateStore.lookup(operationID: operation, expectedBasis: fixture.source.basis) == accepted)
        await #expect(throws: DomainValidationError.expired) {
            try await host.bind(
                authorized: historical,
                choice: .init(
                    externalAccountID: "external-one",
                    unit: .init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)),
                source: fixture.source, operationID: UUID())
        }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [accepted.connection])
    }

}

final class ConnectorTestClock: Sendable {
    private let value: Mutex<Date>
    init(_ instant: Date) { value = Mutex(instant) }
    func read() -> Date { value.withLock { $0 } }
    func advance(to instant: Date) { value.withLock { $0 = instant } }
}
actor ConnectorSlowReceiptStore: NativeConnectorStore {
    let real: SwiftDataConnectorStore
    private var continuation: CheckedContinuation<Void, Never>?
    private var watcher: CheckedContinuation<Void, Never>?
    private var started = false
    init(real: SwiftDataConnectorStore) { self.real = real }
    func lookup(operationID: UUID, expectedBasis: CalculationReadBasis) async throws -> NativeConnectorReceipt? {
        let result = try await real.lookup(operationID: operationID, expectedBasis: expectedBasis)
        await withCheckedContinuation { continuation in
            self.continuation = continuation; started = true; watcher?.resume(); watcher = nil
        }
        return result
    }
    func connections(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorConnection] {
        try await real.connections(expectedBasis: expectedBasis)
    }
    func receipts(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorReceipt] {
        try await real.receipts(expectedBasis: expectedBasis)
    }
    func provenance(expectedBasis: CalculationReadBasis) async throws -> NativeConnectorProvenance {
        try await real.provenance(expectedBasis: expectedBasis)
    }
    func accept(_ mutation: NativeConnectorMutation) async throws -> NativeConnectorReceipt {
        try await real.accept(mutation)
    }
    func waitForRead() async {
        if started { return }
        await withCheckedContinuation { watcher = $0 }
    }
    func release() { continuation?.resume(); continuation = nil }
}
