import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

#if os(macOS)
    extension NativeOperationalProtectionTests {
        @Test func originalFinancialFactsAndOutputRemainReadableEvidenceWithoutRecoveryCodes() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let registry = try await fixture.registry.read()
            let original = try await fixture.store.save(
                .init(prepared: fixture.prepared, registry: registry.basis), expectedRevision: nil)
            let history = try await fixture.store.history(spaceIDs: registry.books.map(\.spaceID), registry: registry)
            let record = try #require(history.first)
            #expect(history.count == 1 && record.identity.artifactID == fixture.prepared.id)
            #expect(record.facts == fixture.prepared.archive.books.map(\.source))
            #expect(record.output == .init(kind: .protectedBackup, bytes: fixture.prepared.payload.bytes))
            #expect(record.lifecycle.state == original.state && record.identity.revision == original.revision)
        }
    }

    extension NativeOperationalProtectionTests {
        @Test func actualReadOnlyFileEvidenceSurvivesCurrentFormatEncodingWithoutUserCode() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let registry = try await fixture.registry.read()
            _ = try await fixture.store.save(
                .init(prepared: fixture.prepared, registry: registry.basis), expectedRevision: nil)
            let history = try await fixture.store.history(spaceIDs: registry.books.map(\.spaceID), registry: registry)
            let archive = try NativeDataArchive(
                capturedAt: Date(timeIntervalSince1970: 500), books: fixture.actual.archive.books,
                preferences: fixture.actual.archive.preferences,
                evidence: .init(protectedRestores: [], deliveryHistory: history))
            let bytes = try NativeDataArchiveCodec.encode(archive)
            let decoded = try NativeDataArchiveCodec.decode(bytes)
            #expect(decoded.deliveryHistory == history && !history.isEmpty)
            if case .protectedBackup(let backup) = fixture.prepared.payload {
                let leaksCode = bytes.range(of: Data(backup.recoveryCode.displayText.utf8)) != nil
                let leaksRawKey = bytes.range(of: backup.recoveryCode.keyMaterial) != nil
                #expect(!leaksCode && !leaksRawKey)
            }
        }
    }

    extension NativeOperationalProtectionTests {
        @Test func actualCaptureAndPrivateRestoreKeepReadOnlyOriginalDeliveryEvidence() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let registry = try await fixture.registry.read()
            _ = try await fixture.store.save(
                .init(prepared: fixture.prepared, registry: registry.basis), expectedRevision: nil)
            let original = try #require(registry.books.first)
            let preferences = try deliveryPreferenceSources(fixture)
            let service = NativeDataSnapshotService(
                registry: fixture.registry,
                source: { id in
                    guard id == original.spaceID else { throw DomainValidationError.scopeMismatch }
                    return try deliveryBookSource(fixture, descriptor: original)
                }, preferences: preferences, restoreIntents: fixture.registry, deliveryHistory: fixture.store)
            let captured = try await service.capture(spaceIDs: [original.spaceID], at: Date(timeIntervalSince1970: 600))
            let expected = try await fixture.store.history(spaceIDs: [original.spaceID], registry: registry)
            #expect(captured.deliveryHistory == expected && !expected.isEmpty)
            let source = try #require(captured.books.first?.source)
            let review = try await NativeReviewedLocalRestore.prepare(
                archive: captured,
                registry: fixture.registry.read(), authority: .selectedBook(source.basis),
                names: ["Read-only file evidence"])
            let accepted = try await fixture.registry.restore(review, at: Date(timeIntervalSince1970: 601))
            let destination = try #require(accepted.receipt.destinations.first?.book)
            let imported = try await fixture.registry.importedSources(spaceID: destination.spaceID)
            #expect(imported.first?.deliveryHistory == expected)
            let reexport = NativeDataSnapshotService(
                registry: fixture.registry,
                source: { id in
                    guard id == destination.spaceID else { throw DomainValidationError.scopeMismatch }
                    return try deliveryBookSource(fixture, descriptor: destination)
                }, preferences: preferences, restoreIntents: fixture.registry, deliveryHistory: fixture.store)
            let next = try await reexport.capture(spaceIDs: [destination.spaceID], at: Date(timeIntervalSince1970: 602))
            #expect(next.deliveryHistory.isEmpty)
            #expect(next.books.first?.importedSources.first?.deliveryHistory == expected)
            #expect(try await fixture.store.pending().count == 1)
            #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(next)) == next)
        }
    }

    extension NativeOperationalProtectionTests {
        @Test func partialMultiBookOutputCannotLeakThroughCaptureOrImportedProvenance() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let original = try #require(fixture.actual.archive.books.first)
            let created = try await fixture.registry.restore(
                .prepare(
                    archive: fixture.actual.archive,
                    registry: fixture.registry.read(), authority: .selectedBook(original.source.basis),
                    names: ["Second source"]), at: Date(timeIntervalSince1970: 700))
            let second = try #require(created.receipt.destinations.first?.book)
            let secondRead = try await deliveryBookSource(fixture, descriptor: second).repository.read(
                spaceID: second.spaceID)
            let secondBook = try NativeDataBookSnapshot(
                source: secondRead,
                connectors: .init(basis: secondRead.basis, connections: [], receipts: []),
                inputs: .init(
                    drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                    local: .init(cancelledCommands: [], overview: .fresh(for: secondRead))))
            let combined = try NativeDataArchive(
                capturedAt: Date(timeIntervalSince1970: 701),
                books: [original, secondBook], preferences: fixture.actual.archive.preferences,
                evidence: .init(protectedRestores: [], deliveryHistory: []))
            let prepared = try fixture.actual.preparation.prepare(combined, format: .json)
            let current = try await fixture.registry.read()
            _ = try await fixture.store.save(.init(prepared: prepared, registry: current.basis), expectedRevision: nil)
            await #expect(throws: DomainValidationError.scopeMismatch) {
                _ = try await fixture.store.history(spaceIDs: [original.source.basis.spaceID], registry: current)
            }
            let history = try await fixture.store.history(spaceIDs: current.books.map(\.spaceID), registry: current)
            let complete = try NativeDataArchive(
                capturedAt: Date(timeIntervalSince1970: 702), books: combined.books,
                preferences: combined.preferences, evidence: .init(protectedRestores: [], deliveryHistory: history))
            let restored = try await fixture.registry.restore(
                .prepare(
                    archive: complete, registry: current,
                    authority: .selectedBook(secondRead.basis),
                    names: ["First readonly source", "Second readonly source"]), at: Date(timeIntervalSince1970: 703))
            let destinations = restored.receipt.destinations.map(\.book)
            let preferences = try deliveryPreferenceSources(fixture)
            let service = NativeDataSnapshotService(
                registry: fixture.registry,
                source: { id in
                    guard let descriptor = destinations.first(where: { $0.spaceID == id }) else {
                        throw DomainValidationError.scopeMismatch
                    }
                    return try deliveryBookSource(fixture, descriptor: descriptor)
                }, preferences: preferences, restoreIntents: fixture.registry, deliveryHistory: fixture.store)
            await #expect(throws: DomainValidationError.scopeMismatch) {
                _ = try await service.capture(spaceIDs: [destinations[0].spaceID], at: Date(timeIntervalSince1970: 704))
            }
            let copied = try await service.capture(
                spaceIDs: destinations.map(\.spaceID), at: Date(timeIntervalSince1970: 705))
            #expect(copied.deliveryHistory.isEmpty)
            #expect(copied.books.allSatisfy { $0.importedSources.last?.deliveryHistory == history })
            #expect(try await fixture.store.pending().count == 1)
        }
    }

    extension NativeOperationalProtectionTests {
        @Test func completeDeletionRequiresOriginalFileAndOperationalKeyCleanupAcrossRestart() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let current = try await fixture.registry.read()
            _ = try await fixture.store.save(
                .init(prepared: fixture.prepared, registry: current.basis), expectedRevision: nil)
            let original = try #require(fixture.actual.archive.books.first?.source)
            let review = try await fixture.registry.prepareDeletion(source: original.basis, replacementSpaceID: nil)
            let accepted = try await fixture.registry.delete(review, at: Date(timeIntervalSince1970: 800))
            #expect(accepted.cleanup == .complete)
            let deniedKeys = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: RemovalFailureProtection(actual: fixture.crypto))
            let aggregate = NativeDataAggregateDeletionRecovery(
                registry: fixture.registry, files: fixture.registry, deliveries: deniedKeys)
            #expect(try await aggregate.pendingDeletionCleanup() == [accepted.receipt])
            let deferred = try await aggregate.retryDeletionCleanup(
                operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
            #expect(deferred.cleanup == .deferred && deferred.receipt == accepted.receipt)
            let reopened = NativeDataAggregateDeletionRecovery(
                registry: fixture.registry, files: fixture.registry, deliveries: fixture.store)
            #expect(try await reopened.pendingDeletionCleanup() == [accepted.receipt])
            let complete = try await reopened.retryDeletionCleanup(
                operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
            #expect(complete.cleanup == .complete && complete.receipt == accepted.receipt)
            #expect(try await reopened.pendingDeletionCleanup().isEmpty)
            #expect(try await fixture.store.read(artifactID: fixture.prepared.id) == nil)
        }
    }

    extension NativeOperationalProtectionTests {
        @Test func changedOrUnreadableClosingEvidenceCannotReturnACompleteSnapshot() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let registry = try await fixture.registry.read()
            _ = try await fixture.store.save(
                .init(prepared: fixture.prepared, registry: registry.basis), expectedRevision: nil)
            let descriptor = try #require(registry.books.first)
            let source = try deliveryBookSource(fixture, descriptor: descriptor)
            let preferences = try deliveryPreferenceSources(fixture)
            let changing = ClosingDeliveryEvidence(store: fixture.store, failClosingRead: false)
            let service = NativeDataSnapshotService(
                registry: fixture.registry, source: { _ in source },
                preferences: preferences, restoreIntents: fixture.registry, deliveryHistory: changing)
            await #expect(throws: DomainValidationError.conflict) {
                _ = try await service.capture(spaceIDs: [descriptor.spaceID], at: Date())
            }
            let unavailable = ClosingDeliveryEvidence(store: fixture.store, failClosingRead: true)
            let failed = NativeDataSnapshotService(
                registry: fixture.registry, source: { _ in source },
                preferences: preferences, restoreIntents: fixture.registry, deliveryHistory: unavailable)
            await #expect(throws: NativeDataOperationalProtectionError.unavailable) {
                _ = try await failed.capture(spaceIDs: [descriptor.spaceID], at: Date())
            }
            let foreign = try NativeLocalRegistryRead(
                basis: .init(
                    storeID: UUID(), principal: registry.basis.principal,
                    revision: registry.basis.revision), books: registry.books, selectedSpaceID: registry.selectedSpaceID
            )
            await #expect(throws: DomainValidationError.conflict) {
                _ = try await fixture.store.history(spaceIDs: [descriptor.spaceID], registry: foreign)
            }
        }
    }

    private actor ClosingDeliveryEvidence: NativeDataDeliveryHistoryReading {
        let store: SwiftDataDeferredDeliveryStore
        let failClosingRead: Bool
        var reads = 0
        init(store: SwiftDataDeferredDeliveryStore, failClosingRead: Bool) {
            self.store = store; self.failClosingRead = failClosingRead
        }
        func history(
            spaceIDs: [SpaceID], registry: NativeLocalRegistryRead
        ) async throws -> [NativeDataDeliveryHistory] {
            reads += 1
            if reads > 1, failClosingRead { throw NativeDataOperationalProtectionError.unavailable }
            let history = try await store.history(spaceIDs: spaceIDs, registry: registry)
            if reads == 1, !failClosingRead { try await changeFirst(history) }
            return history
        }
        private func changeFirst(_ history: [NativeDataDeliveryHistory]) async throws {
            guard let first = history.first else { return }
            guard let original = try await store.read(artifactID: first.identity.artifactID) else { return }
            _ = try await store.save(
                .init(
                    prepared: original.prepared, registry: original.registry,
                    revision: original.revision, state: .ready), expectedRevision: original.revision)
        }
    }

    private func deliveryBookSource(
        _ fixture: DeferredDiskFixture, descriptor: NativeLocalBook
    ) throws -> NativeDataSnapshotBookSource {
        let root = fixture.actual.root
        let folder = descriptor.directoryURL(in: root)
        let repository = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: root), spaceID: descriptor.spaceID, localOwner: fixture.owner,
            clock: Date.init)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: folder.appending(path: "ledger-reviews.sqlite"), spaceID: descriptor.spaceID)
        return .init(
            spaceID: descriptor.spaceID, repository: repository,
            connectors: try SwiftDataConnectorStore(
                storeURL: folder.appending(path: "connections.sqlite"),
                ledger: repository, spaceID: descriptor.spaceID, options: .init(clock: Date.init)),
            inputs: .init(
                entry: try SwiftDataEntryDraftStore(
                    storeURL: folder.appending(path: "basis-entry-drafts.sqlite"), spaceID: descriptor.spaceID),
                planning: try SwiftDataPlanningDraftStore(
                    storeURL: folder.appending(path: "planning-drafts.sqlite"), spaceID: descriptor.spaceID),
                analysis: try SwiftDataAnalysisHistoryStore(
                    storeURL: folder.appending(path: "analysis-history.sqlite"), spaceID: descriptor.spaceID),
                reviews: reviews,
                local: .init(
                    cancellations: SwiftDataReviewedCommandExecutor(ledger: repository, reviews: reviews),
                    overview: try SwiftDataOverviewStore(storeURL: folder.appending(path: "overview.sqlite"))))
        )
    }

    private func deliveryPreferenceSources(
        _ fixture: DeferredDiskFixture
    ) throws -> NativeDataSnapshotPreferenceSources {
        let root = fixture.actual.root
        return .init(
            entry: try SwiftDataEntryDefaultsStore(storeURL: root.appending(path: "entry-defaults.sqlite")),
            currency: try SwiftDataCurrencyStore(storeURL: root.appending(path: "currency.sqlite")),
            notifications: try SwiftDataNotificationStore(storeURL: root.appending(path: "notifications.sqlite")),
            presentation: .init(
                appearance: try SwiftDataAppearanceStore(storeURL: root.appending(path: "appearance.sqlite")),
                interface: try SwiftDataInterfaceStore(storeURL: root.appending(path: "interface.sqlite")),
                authenticationPreference: { false }))
    }

#endif
