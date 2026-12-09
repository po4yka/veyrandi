import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorBoundaryTests {
    @Test func registrationIsExplicitAndEligibilityNeverGuessesRegionOrDataset() throws {
        let one = try ConnectorTestAdapter(id: "one")
        #expect(throws: DomainValidationError.duplicateIdentity) { try NativeConnectorRegistry(adapters: [one, one]) }
        let registry = try NativeConnectorRegistry(adapters: [one])
        #expect(registry.discovery(region: "EU", scopes: [.accounts]).isEmpty)
        #expect(registry.discovery(region: "GE", scopes: [.accounts, .trades]).isEmpty)
        #expect(throws: (any Error).self) {
            try NativeConnectorManifest(
                identity: .init(id: "bad", revision: "1", recipient: "Recipient"),
                capabilities: .init(regions: ["GE"], scopes: [.accounts]),
                transport: .init(
                    origins: [#require(URL(string: "http://example.test"))],
                    callback: #require(URL(string: "https://example.test/callback")), authentication: .oauth))
        }
    }
    @Test func wrongCallbackAndExecutionPermissionsNeverActivateReadGrant() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try ConnectorTestAdapter(id: "one", permissions: ["withdrawal"])
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        await #expect(throws: DomainValidationError.conflict) {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(attemptID: UUID(), callbackURL: adapter.manifest.callback), operationID: UUID())
        }
        await #expect(throws: (any Error).self) {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
                operationID: UUID())
        }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [pending.connection])
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }
    @Test func originalReceiptSurvivesLostAcknowledgementAndChangedPayloadCannotReplay() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let mutation = try fixture.pendingMutation()
        let failing = try fixture.reopen(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw ConnectorTestError.acknowledgement }
        })
        await #expect(throws: ConnectorTestError.acknowledgement) {
            try await failing.accept(mutation)
        }
        let reopened = try fixture.reopen()
        let receipt = try #require(
            try await reopened.lookup(operationID: mutation.operationID, expectedBasis: fixture.source.basis))
        #expect(try await reopened.accept(mutation) == receipt)
        let other = try fixture.pendingMutation(operationID: mutation.operationID)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.accept(other)
        }
        #expect(try await reopened.connections(expectedBasis: fixture.source.basis) == [receipt.connection])
    }
    @Test func beforeSaveReadonlyAndForeignAuthorityCannotProduceAnyReceipt() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let mutation = try fixture.pendingMutation()
        let failing = try fixture.reopen(observer: { stage in
            if stage == .beforeSave { throw ConnectorTestError.beforeSave }
        })
        await #expect(throws: ConnectorTestError.beforeSave) {
            try await failing.accept(mutation)
        }
        #expect(
            try await fixture.store.lookup(operationID: mutation.operationID, expectedBasis: fixture.source.basis)
                == nil)
        let readonly = try fixture.reopen(storageAllowsSave: false)
        await #expect(throws: (any Error).self) { try await readonly.accept(mutation) }
        for basis in try fixture.foreignBases() {
            let wrong = NativeConnectorMutation(
                operationID: UUID(), basis: basis, expectedRevision: nil, connection: mutation.connection)
            await #expect(throws: (any Error).self) { try await fixture.store.accept(wrong) }
        }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis).isEmpty)
    }
    @Test func competingPendingMutationCannotOvertakeCurrentRevision() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let host = NativeConnectorHost(
            registry: try .init(adapters: [ConnectorTestAdapter(id: "one")]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let cancelled = try await host.cancel(pending: pending, source: fixture.source, operationID: UUID())
        #expect(cancelled.connection.phase == .cancelled)
        await #expect(throws: DomainValidationError.conflict) {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(
                    attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
                operationID: UUID())
        }
        #expect(try await fixture.reopen().connections(expectedBasis: fixture.source.basis) == [cancelled.connection])
    }
}

enum ConnectorTestError: Error { case beforeSave, acknowledgement }
extension ConnectorFixture {
    func prepare(host: NativeConnectorHost) async throws -> NativeConnectorReceipt {
        try await host.prepareAuthorization(
            selection: .init(connectorID: "one", region: "GE", scopes: [.accounts, .balances]), source: source,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
    }
    func pendingMutation(operationID: UUID = UUID()) throws -> NativeConnectorMutation {
        let connection = try NativeConnectorConnection(
            id: UUID(), manifest: ConnectorTestAdapter(id: "one").manifest,
            region: "GE", selectedScopes: [.accounts, .balances], attemptID: UUID(), phase: .authorizing)
        return .init(operationID: operationID, basis: source.basis, expectedRevision: nil, connection: connection)
    }
    func foreignBases() throws -> [CalculationReadBasis] {
        let basis = source.basis
        let otherSpace = SpaceID()
        return try [
            .init(
                spaceID: otherSpace, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: basis.storeGeneration,
                accessRevision: .init(spaceID: otherSpace, generation: .initial)),
            .init(
                spaceID: basis.spaceID, principal: .init(), storeID: basis.storeID,
                storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision),
            .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: UUID(),
                storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision),
            .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: basis.storeGeneration.advanced(), accessRevision: basis.accessRevision),
            .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: basis.storeGeneration,
                accessRevision: .init(spaceID: basis.spaceID, generation: .init(42))),
        ]
    }
}
