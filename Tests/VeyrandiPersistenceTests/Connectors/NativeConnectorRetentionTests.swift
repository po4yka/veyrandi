import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

struct NativeConnectorRetentionTests {
    private static let selection = NativeConnectorAuthorizationSelection(
        connectorID: "one", region: "GE", scopes: [.accounts, .balances])

    private func host(_ store: SwiftDataConnectorStore) throws -> NativeConnectorHost {
        NativeConnectorHost(registry: try .init(adapters: [ConnectorTestAdapter(id: "one")]), store: store)
    }

    @Test("After a sync rebuild the connections stay readable as evidence, and a grant does not continue")
    func rebuildKeepsEvidenceAndStopsTheGrant() async throws {
        let fixture = try await ConnectorFixture()
        defer { fixture.dispose() }
        let base = fixture.base
        let host = try host(fixture.store)
        let pending = try await host.prepareAuthorization(
            selection: Self.selection, source: fixture.source,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
            operationID: UUID())

        // A command of another device sorts before the local command, so the book is rebuilt.
        let other = try SwiftDataLedgerRepository(
            storeURL: fixture.folder.appending(path: "other-device.sqlite"), spaceID: base.space,
            localOwner: base.owner)
        let earlier = base.instant.addingTimeInterval(-10)
        let account = try Account(
            metadata: .init(spaceID: base.space, createdAt: earlier), name: "Earlier account", type: .cash)
        _ = try await other.commit(
            base.command("earlier", [.account(account)]),
            expectedBasis: other.read(spaceID: base.space).basis, at: earlier)
        let merge = try await fixture.ledger.merge(
            other.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        #expect(merge.replayed)
        let current = try await fixture.ledger.read(spaceID: base.space)
        #expect(current.basis.accessRevision != fixture.source.basis.accessRevision)

        for store in [fixture.store, try fixture.reopen()] {
            let evidence = try await store.provenance(expectedBasis: current.basis)
            #expect(evidence.connections == [NativeConnectorEvidence(authorized.connection)])
            #expect(evidence.receipts.count == 2)
            #expect(try await store.connections(expectedBasis: current.basis) == [authorized.connection])
            #expect(
                try await store.lookup(operationID: authorized.original.operationID, expectedBasis: current.basis)
                    == authorized)
        }

        // The grant was reviewed under the earlier access revision: the host and the store both refuse it.
        await #expect(throws: DomainValidationError.conflict) {
            try await host.bind(
                authorized: authorized,
                choice: .init(
                    externalAccountID: "external-one", unit: .init(spaceID: base.space, id: base.sourceUnit.id)),
                source: current, operationID: UUID())
        }
        let binding = NativeSourceBinding(
            externalAccountID: "external-one", accountID: base.source.id.rawValue,
            unitID: base.sourceUnit.id.rawValue, currency: "EUR")
        let bound = try authorized.connection.replacing(
            phase: .bound, revision: authorized.connection.revision,
            read: .init(
                grant: authorized.connection.grant, accounts: authorized.connection.accounts, bindings: [binding]))
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.store.accept(
                .init(
                    operationID: UUID(), basis: current.basis, expectedRevision: authorized.connection.revision,
                    connection: bound))
        }

        // A new connection starts under the current access revision, next to the earlier evidence.
        _ = try await host.prepareAuthorization(
            selection: Self.selection, source: current,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
        let evidence = try await fixture.store.provenance(expectedBasis: current.basis)
        #expect(evidence.connections.count == 2)
        #expect(evidence.receipts.count == 3)
    }

    @Test("The store keeps the newest receipts and the receipt of each connection, and new mutations go on")
    func receiptsAboveTheLimitLeaveTheStore() async throws {
        let fixture = try await ConnectorFixture()
        defer { fixture.dispose() }
        var options = NativeConnectorStoreOptions()
        options.receiptLimit = 3
        let store = try SwiftDataConnectorStore(
            storeURL: fixture.storeURL, ledger: fixture.ledger, spaceID: fixture.base.space, options: options)
        let host = try host(store)
        var authorizations: [NativeConnectorReceipt] = []
        var first: NativeConnectorReceipt?
        for _ in 0..<3 {
            let pending = try await host.prepareAuthorization(
                selection: Self.selection, source: fixture.source,
                identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
            first = first ?? pending
            authorizations.append(
                try await host.finishAuthorization(
                    pending: pending,
                    callback: .init(
                        attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
                    operationID: UUID()))
        }
        // Six mutations were accepted with a limit of three: the three receipts of the current states stay.
        let receipts = try await store.receipts(expectedBasis: fixture.source.basis)
        #expect(Set(receipts) == Set(authorizations))
        let started = try #require(first)
        #expect(
            try await store.lookup(operationID: started.original.operationID, expectedBasis: fixture.source.basis)
                == nil)
        // The retry of an operation whose receipt left the store changes nothing.
        await #expect(throws: DomainValidationError.conflict) { try await store.accept(started.original) }
        #expect(try await store.connections(expectedBasis: fixture.source.basis).count == 3)
        // The evidence of each connection starts at its retained receipt and stays valid, also after a reopen.
        let evidence = try await store.provenance(expectedBasis: fixture.source.basis)
        #expect(evidence.receipts.count == 3)
        #expect(evidence.connections.count == 3)
        let reopened = try SwiftDataConnectorStore(
            storeURL: fixture.storeURL, ledger: fixture.ledger, spaceID: fixture.base.space, options: options)
        #expect(try await reopened.provenance(expectedBasis: fixture.source.basis) == evidence)
    }
}
