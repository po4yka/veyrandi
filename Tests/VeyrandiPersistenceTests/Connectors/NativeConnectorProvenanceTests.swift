import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorProvenanceTests {
    @Test func checkedEvidenceCanDecodeWithoutRebuildingAnActiveGrant() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let pending = try await fixture.store.accept(fixture.pendingMutation())
        let evidence = NativeConnectorReceiptEvidence(pending)
        let decoded = try JSONDecoder().decode(
            NativeConnectorEvidence.self,
            from: JSONEncoder().encode(evidence.accepted))
        let reconstructed = try NativeConnectorReceiptEvidence(
            operationID: evidence.operationID,
            basis: evidence.basis, expectedRevision: evidence.expectedRevision,
            reviewed: evidence.reviewed, accepted: decoded)
        #expect(reconstructed == evidence)
        #expect(throws: (any Error).self) {
            try NativeConnectorReceiptEvidence(
                operationID: evidence.operationID, basis: evidence.basis,
                expectedRevision: evidence.expectedRevision, reviewed: decoded, accepted: evidence.reviewed)
        }
    }
    @Test func receiptAndProvenanceReadsRejectForeignCurrentAuthority() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let receipt = try await fixture.store.accept(fixture.pendingMutation())
        let basis = fixture.source.basis
        let forged = [
            try CalculationReadBasis(
                spaceID: basis.spaceID, principal: basis.principal, storeID: UUID(),
                storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision),
            try CalculationReadBasis(
                spaceID: basis.spaceID, principal: .init(), storeID: basis.storeID,
                storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision),
            try CalculationReadBasis(
                spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: basis.storeGeneration,
                accessRevision: .init(spaceID: basis.spaceID, generation: .init(42))),
        ]
        for value in forged {
            await #expect(throws: DomainValidationError.conflict) {
                try await fixture.store.receipts(expectedBasis: value)
            }
            await #expect(throws: DomainValidationError.conflict) {
                try await fixture.store.provenance(expectedBasis: value)
            }
        }
        #expect(try await fixture.store.receipts(expectedBasis: basis) == [receipt])
    }
    @Test func originalReceiptsAndSafeEvidenceSurviveActualReopenWithoutCredentials() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try ConnectorTestAdapter(id: "one")
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        let bound = try await host.bind(
            authorized: authorized,
            choice: .init(
                externalAccountID: "external-one",
                unit: .init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)),
            source: fixture.source, operationID: UUID())
        let reopened = try fixture.reopen()
        #expect(try await reopened.receipts(expectedBasis: fixture.source.basis) == [pending, authorized, bound])
        let evidence = try await reopened.provenance(expectedBasis: fixture.source.basis)
        try evidence.requireValid(source: fixture.source)
        #expect(evidence.basis == fixture.source.basis)
        #expect(evidence.connections == [NativeConnectorEvidence(bound.connection)])
        #expect(evidence.receipts.map(\.operationID) == [pending, authorized, bound].map(\.original.operationID))
        #expect(evidence.connections.first?.bindings.first?.unitID == fixture.base.sourceUnit.id.rawValue)
        let json = try #require(String(data: JSONEncoder().encode(evidence.connections), encoding: .utf8))
        #expect(!json.contains(try #require(authorized.connection.grant?.credentialHandle.uuidString)))
        #expect(!json.contains("credentialHandle"))
        #expect(!json.contains("grant"))
        #expect(!json.contains("callback"))
        #expect(evidence.connections.first?.historicalExpiry == authorized.connection.grant?.expiresAt)
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }
}
