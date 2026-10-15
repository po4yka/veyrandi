import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

struct NativeConnectorEvidenceConstructionTests {
    @Test func closedOrderedWireCanConstructExactEvidenceWithoutAReadGrant() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let pending = try await fixture.store.accept(fixture.pendingMutation())
        let evidence = NativeConnectorEvidence(pending.connection)
        let decoded = try NativeConnectorEvidence(
            identity: .init(
                connectionID: evidence.connectionID,
                manifest: .init(
                    id: evidence.connectorID, revision: evidence.manifestRevision, recipient: evidence.recipient),
                region: evidence.region, scopes: evidence.scopes),
            state: .init(generation: evidence.generation, revision: evidence.revision, phase: evidence.phase),
            read: .init(
                historicalExpiry: evidence.historicalExpiry, accounts: evidence.accounts, bindings: evidence.bindings))
        #expect(decoded == evidence)
    }
    @Test func directEvidenceRejectsBoundsExpiryAndImpossibleReadStates() throws {
        let identity = NativeConnectorEvidenceIdentity(
            connectionID: UUID(),
            manifest: .init(id: "one", revision: "1", recipient: "Synthetic recipient"), region: "GE",
            scopes: [.accounts])
        let account = try NativeSourceAccount(id: "one", name: "Synthetic account", currencies: ["EUR"])
        let bounded = NativeConnectorEvidenceIdentity(
            connectionID: UUID(),
            manifest: .init(id: String(repeating: "x", count: 129), revision: "1", recipient: "Synthetic recipient"),
            region: "GE", scopes: [.accounts])
        #expect(throws: (any Error).self) {
            try NativeConnectorEvidence(
                identity: bounded, state: .init(generation: 0, revision: 1, phase: .authorizing),
                read: .init(historicalExpiry: nil, accounts: [], bindings: []))
        }
        #expect(throws: (any Error).self) {
            try NativeConnectorEvidence(
                identity: identity, state: .init(generation: 0, revision: 1, phase: .bound),
                read: .init(historicalExpiry: nil, accounts: [], bindings: []))
        }
        #expect(throws: (any Error).self) {
            try NativeConnectorEvidence(
                identity: identity, state: .init(generation: 0, revision: 1, phase: .authorized),
                read: .init(historicalExpiry: Date(timeIntervalSince1970: .infinity), accounts: [account], bindings: [])
            )
        }
        #expect(throws: (any Error).self) {
            try NativeConnectorEvidence(
                identity: identity, state: .init(generation: 0, revision: 1, phase: .authorized),
                read: .init(historicalExpiry: Date(), accounts: [account, account], bindings: []))
        }
    }
}
