import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorDataCaptureBoundaryTests {
    @Test(arguments: [ConnectorCaptureBoundary.Mode.changed, .failed, .foreignBasis])
    func nonemptyFamilyCannotBeOmittedWhenItsClosingReadChanges(mode: ConnectorCaptureBoundary.Mode) async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let host = NativeConnectorHost(
            registry: try .init(adapters: [ConnectorTestAdapter(id: "one")]), store: fixture.connectors)
        let pending = try await host.prepareAuthorization(
            selection: .init(connectorID: "one", region: "GE", scopes: [.accounts, .balances]), source: source,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
        let boundary = ConnectorCaptureBoundary(store: fixture.connectors, pending: pending, mode: mode)
        let book = NativeDataSnapshotBookSource(
            spaceID: fixture.space, repository: fixture.disk.repository, connectors: boundary,
            inputs: fixture.inputStores)
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { _ in book }, preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: fixture.deliveryHistory)
        do {
            _ = try await service.capture(spaceIDs: [fixture.space], at: fixture.instant)
            Issue.record("An unchecked selected connection family produced a ready archive")
        } catch {
            switch mode {
            case .changed: #expect(error as? DomainValidationError == .conflict)
            case .failed: #expect(error as? ConnectorCaptureFault == .failedRead)
            case .foreignBasis: #expect(error as? DomainValidationError == .scopeMismatch)
            }
        }
        #expect(try await fixture.disk.repository.read(spaceID: fixture.space) == source)
        #expect(try await fixture.registry.read() == fixture.registryRead)
        #expect(
            try await fixture.connectors.lookup(
                operationID: pending.original.operationID, expectedBasis: source.basis) == pending)
    }
}

enum ConnectorCaptureFault: Error { case failedRead }

/// A controlled read boundary mutates the real operation store without financial effects.
actor ConnectorCaptureBoundary: NativeConnectorProvenanceReading {
    enum Mode: Sendable { case changed, failed, foreignBasis }
    let store: SwiftDataConnectorStore
    let pending: NativeConnectorReceipt
    let mode: Mode
    private var reads = 0
    init(store: SwiftDataConnectorStore, pending: NativeConnectorReceipt, mode: Mode) {
        self.store = store; self.pending = pending; self.mode = mode
    }
    func provenance(expectedBasis: CalculationReadBasis) async throws -> NativeConnectorProvenance {
        reads += 1
        if mode == .failed { throw ConnectorCaptureFault.failedRead }
        let actual = try await store.provenance(expectedBasis: expectedBasis)
        if mode == .foreignBasis {
            let foreign = try CalculationReadBasis(
                spaceID: actual.basis.spaceID, principal: actual.basis.principal, storeID: UUID(),
                storeGeneration: actual.basis.storeGeneration, accessRevision: actual.basis.accessRevision)
            return .init(basis: foreign, connections: actual.connections, receipts: actual.receipts)
        }
        if mode == .changed, reads == 1 {
            let cancelled = try pending.connection.replacing(
                phase: .cancelled, generation: pending.connection.generation + 1)
            _ = try await store.accept(
                .init(
                    operationID: UUID(), basis: expectedBasis,
                    expectedRevision: pending.connection.revision, connection: cancelled))
        }
        return actual
    }
}
