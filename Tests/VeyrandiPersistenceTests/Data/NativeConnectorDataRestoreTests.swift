import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorDataRestoreTests {
    @Test func privateCopyRetainsOriginalBindingsWithoutActivatingSourceAccess() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let initial = try await fixture.disk.repository.read(spaceID: fixture.space)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let alternate = try Account(metadata: metadata, name: "Alternate same-currency account", type: .bank)
        let alternateUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: alternate.id), currency: .eur)
        let additional = try LedgerCommand(
            identity: .init(payloadDigest: "Second actual same-currency account unit"),
            operations: [.account(alternate), .unit(alternateUnit)], authorDeviceID: UUID())
        let source = try await fixture.disk.repository.commit(
            additional, expectedBasis: initial.basis, at: fixture.instant
        ).read
        let adapter = try ConnectorTestAdapter(id: "one")
        let host = NativeConnectorHost(
            registry: try .init(adapters: [adapter]), store: fixture.connectors, clock: Date.init)
        let pending = try await host.prepareAuthorization(
            selection: .init(connectorID: "one", region: "GE", scopes: [.accounts, .balances]), source: source,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        let unit = try #require(source.ledger.units.first)
        let bound = try await host.bind(
            authorized: authorized,
            choice: .init(externalAccountID: "external-one", unit: .init(spaceID: fixture.space, id: unit.id)),
            source: source, operationID: UUID())
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registryRead, authority: .selectedBook(source.basis),
            names: ["Retained connection evidence"])
        _ = try await fixture.registry.restore(review, at: fixture.instant)
        let descriptor = try #require(review.destinations.first?.book)
        let restored = try fixture.restoredSource(descriptor)
        let read = try await restored.repository.read(spaceID: descriptor.spaceID)
        let active = try await restored.connectors.provenance(expectedBasis: read.basis)
        #expect(active.connections.isEmpty && active.receipts.isEmpty)
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { _ in restored }, preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: fixture.deliveryHistory)
        let captured = try await service.capture(spaceIDs: [descriptor.spaceID], at: fixture.instant)
        let original = try #require(captured.books.first?.importedSources.first)
        #expect(original.connectors == archive.books.first?.connectors)
        #expect(original.connectors.connections == [NativeConnectorEvidence(bound.connection)])
        let mapping = try #require(original.connectorBindings.first)
        #expect(original.connectorBindings.count == 1)
        #expect(mapping.connectionID == bound.connection.id)
        #expect(mapping.externalAccountID == "external-one")
        #expect(mapping.source == ScopedReference<AccountUnit>(spaceID: fixture.space, id: unit.id))
        #expect(mapping.destination.spaceID == descriptor.spaceID)
        #expect(mapping.destination.id != unit.id)
        #expect(mapping.currency == unit.currency)
        #expect(read.ledger.units.contains { $0.id == mapping.destination.id && $0.currency == mapping.currency })
        let invalid = NativeDataConnectorBinding(
            connectionID: mapping.connectionID, externalAccountID: mapping.externalAccountID,
            source: mapping.source, destination: mapping.source, currency: mapping.currency)
        let forged = try NativeDataOriginalSource(
            context: .init(
                archiveID: original.archiveID, capturedAt: original.capturedAt, connectorBindings: [invalid]),
            book: .init(source: source, connectors: original.connectors, inputs: original.inputs),
            preferences: original.preferences,
            evidence: .init(protectedRestores: original.protectedRestores, deliveryHistory: original.deliveryHistory))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeDataBookSnapshot(
                source: read, connectors: active, inputs: captured.books[0].inputs, importedSources: [forged])
        }
        let other = try #require(
            read.ledger.units.first { $0.id != mapping.destination.id && $0.currency == mapping.currency })
        let swapped = NativeDataConnectorBinding(
            connectionID: mapping.connectionID, externalAccountID: mapping.externalAccountID,
            source: mapping.source, destination: .init(spaceID: read.basis.spaceID, id: other.id),
            currency: mapping.currency)
        let substituted = try NativeDataOriginalSource(
            context: .init(
                archiveID: original.archiveID, capturedAt: original.capturedAt, connectorBindings: [swapped]),
            book: .init(source: source, connectors: original.connectors, inputs: original.inputs),
            preferences: original.preferences,
            evidence: .init(protectedRestores: original.protectedRestores, deliveryHistory: original.deliveryHistory))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeDataBookSnapshot(
                source: read, connectors: active, inputs: captured.books[0].inputs, importedSources: [substituted])
        }
        try await repeatedRestore(captured, fixture: fixture, source: read, original: original)
        let encoded = try NativeDataArchiveCodec.encode(captured)
        let handle = try #require(authorized.connection.grant?.credentialHandle.uuidString)
        try verifyStoredBindings(in: encoded, mapping: mapping, excluding: handle)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.space) == source)
    }

    private func verifyStoredBindings(in archive: Data, mapping: NativeDataConnectorBinding, excluding handle: String)
        throws
    {
        let object = try #require(JSONSerialization.jsonObject(with: archive) as? [String: Any])
        let books = try #require(object["books"] as? [[String: Any]])
        let packed = try #require(books.first?["importedSources"] as? [String: Any])
        let base64 = try #require(packed["data"] as? String)
        let data = try #require(Data(base64Encoded: base64))
        let history = try (data as NSData).decompressed(using: .lzfse) as Data
        let sources = try #require(JSONSerialization.jsonObject(with: history) as? [String: [[String: Any]]])
        let bindings = try #require(sources["sources"]?.first?["connectorBindings"] as? [[String: Any]])
        #expect(bindings.count == 1)
        #expect(bindings.first?["externalAccountID"] as? String == mapping.externalAccountID)
        #expect(archive.range(of: Data(handle.utf8)) == nil)
        #expect(history.range(of: Data(handle.utf8)) == nil)
        #expect(history.range(of: Data("credentialHandle".utf8)) == nil)
    }

    private func repeatedRestore(
        _ archive: NativeDataArchive, fixture: NativeCaptureFixture, source: FinancialEngineRead,
        original: NativeDataOriginalSource
    ) async throws {
        let review = try await NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registry.read(), authority: .selectedBook(source.basis),
            names: ["Second private copy"])
        _ = try await fixture.registry.restore(review, at: fixture.instant)
        let destination = try #require(review.destinations.first?.book)
        let next = try fixture.restoredSource(destination)
        let read = try await next.repository.read(spaceID: destination.spaceID)
        let origins = try await fixture.registry.importedSources(spaceID: destination.spaceID)
        let retained = try #require(origins.first { $0.archiveID == original.archiveID })
        #expect(retained.connectors == original.connectors)
        #expect(retained.connectorBindings.first?.source == original.connectorBindings.first?.source)
        #expect(retained.connectorBindings.first?.destination.spaceID == destination.spaceID)
        #expect(retained.connectorBindings.first?.destination != original.connectorBindings.first?.destination)
        try retained.requireConnectorDestinations(in: read)
        let active = try await next.connectors.provenance(expectedBasis: read.basis)
        #expect(active.connections.isEmpty && active.receipts.isEmpty)
    }

    @Test func retiringCurrentBookCleansConnectionStoreAndBlocksLateWriters() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let connection = try NativeConnectorConnection(
            id: UUID(), manifest: ConnectorTestAdapter(id: "one").manifest,
            region: "GE", selectedScopes: [.accounts, .balances], attemptID: UUID(), phase: .authorizing)
        let mutation = NativeConnectorMutation(
            operationID: UUID(), basis: source.basis, expectedRevision: nil, connection: connection)
        _ = try await fixture.connectors.accept(mutation)
        let url = fixture.disk.directory.appending(path: "connections.sqlite")
        #expect(FileManager.default.fileExists(atPath: url.path))
        let review = try await fixture.registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        let result = try await fixture.registry.delete(review, at: fixture.instant)
        #expect(result.cleanup == .complete)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(!FileManager.default.fileExists(atPath: url.path + "-wal"))
        #expect(!FileManager.default.fileExists(atPath: url.path + "-shm"))
        await #expect(throws: (any Error).self) {
            try await fixture.connectors.accept(mutation)
        }
        await #expect(throws: (any Error).self) {
            try await fixture.connectors.provenance(expectedBasis: source.basis)
        }
        #expect(throws: (any Error).self) {
            try SwiftDataConnectorStore(
                storeURL: url, ledger: fixture.disk.repository, spaceID: fixture.space, options: .init(clock: Date.init)
            )
        }
    }
}
