import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeDataCaptureTests {
    @Test func capturesAllActualStoresWithoutExecutingPendingInputs() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let before = try await fixture.disk.repository.read(spaceID: fixture.space)
        let captured = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let book = try #require(captured.books.first)
        #expect(book.source == before)
        #expect(book.inputs == fixture.inputs)
        #expect(captured.preferences == fixture.preferences)
        #expect(captured.preferences.presentation.deviceAuthenticationEnabled)
        #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(captured)) == captured)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.space) == before)
        #expect(try await fixture.registry.read() == fixture.registryRead)
    }

    @Test func rejectsFutureAnalysisBasisBeforeProducingAnArchive() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let record = try #require(fixture.inputs.analysis.first)
        let future = try CalculationReadBasis(
            spaceID: source.basis.spaceID, principal: source.basis.principal, storeID: source.basis.storeID,
            storeGeneration: source.basis.storeGeneration.advanced(), accessRevision: source.basis.accessRevision)
        let prepared = NativeAnalysisPrepared(
            request: record.prepared.request, source: future, facts: record.prepared.facts,
            capturedAt: record.prepared.capturedAt, manifestID: record.prepared.manifestID,
            model: record.prepared.model,
            spending: record.prepared.spending, conversation: record.prepared.conversation)
        let changed = NativeAnalysisRecord(
            prepared: prepared, state: record.state, selection: record.selection, revision: record.revision)
        let inputs = NativeDataRetainedInputs(
            drafts: fixture.inputs.drafts, analysis: [changed], commandReviews: fixture.inputs.commandReviews,
            planningDrafts: fixture.inputs.planningDrafts,
            local: .init(cancelledCommands: fixture.inputs.cancelledCommands, overview: fixture.inputs.overview))
        #expect(throws: DomainValidationError.scopeMismatch) {
            _ = try NativeDataBookSnapshot(
                source: source,
                connectors: .init(basis: source.basis, connections: [], receipts: []), inputs: inputs)
        }
    }
    @Test(arguments: [CaptureEntryReadBoundary.Mode.changedInput, .failedRead, .changedLedger])
    func rejectsChangedOrFailedActualBookReads(mode: CaptureEntryReadBoundary.Mode) async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let before = try await fixture.disk.repository.read(spaceID: fixture.space)
        let review = try #require(fixture.inputs.commandReviews.first)
        let boundary = CaptureEntryReadBoundary(fixture: fixture, mode: mode, review: review)
        let service = fixture.makeService(entry: boundary, authentication: { await fixture.auth.read() })
        do {
            _ = try await service.capture(spaceIDs: [fixture.space], at: fixture.instant)
            Issue.record("Changed or failed actual source produced a ready snapshot")
        } catch {
            if mode == .failedRead {
                #expect(error as? CaptureReadFailure == .interrupted)
            } else {
                #expect(error as? DomainValidationError == .conflict)
            }
        }
        let after = try await fixture.disk.repository.read(spaceID: fixture.space)
        #expect(
            mode == .changedLedger
                ? after.basis.storeGeneration == (try before.basis.storeGeneration.advanced()) : after == before)
        #expect(try await fixture.registry.read() == fixture.registryRead)
    }

    @Test func rejectsChangedActualAuthenticationPreferenceAndInvalidScope() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let service = fixture.makeService(
            entry: fixture.inputStores.entry, authentication: { await fixture.auth.changingRead() })
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        }
        await #expect(throws: DomainValidationError.scopeMismatch) {
            _ = try await fixture.service.capture(spaceIDs: [SpaceID()], at: fixture.instant)
        }
        await #expect(throws: DomainValidationError.invalidValue("snapshot scope or time")) {
            _ = try await fixture.service.capture(spaceIDs: [fixture.space, fixture.space], at: fixture.instant)
        }
    }

    @Test func restoredCaptureRetainsOriginalRawAndCancelledEvidenceWithoutActivatingIt() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let source = try #require(archive.books.first?.source)
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registryRead, authority: .selectedBook(source.basis),
            names: ["Synthetic restored capture"])
        _ = try await fixture.registry.restore(review, at: fixture.instant)
        let descriptor = try #require(review.destinations.first?.book)
        let restored = try fixture.restoredSource(descriptor)
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { _ in restored }, preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: fixture.deliveryHistory)
        let captured = try await service.capture(spaceIDs: [descriptor.spaceID], at: fixture.instant)
        let book = try #require(captured.books.first)
        #expect(book.source.ledger.journal.isEmpty)
        #expect(book.inputs.drafts.isEmpty && book.inputs.planningDrafts.isEmpty)
        #expect(
            book.inputs.analysis.isEmpty && book.inputs.commandReviews.isEmpty && book.inputs.cancelledCommands.isEmpty)
        #expect(book.importedSources.first?.inputs == fixture.inputs)
        #expect(book.importedSources.first?.source.basis == source.basis)
        #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(captured)) == captured)
    }

}

struct NativeExpiredBackupCaptureTests {
    @Test func captureAfterRestoreRemovesExpiredContentFromHistoricalFactsAndImportedSources() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let now = fixture.instant
        let marker = "synthetic-historical-record-note"
        let current = try await fixture.disk.repository.read(spaceID: fixture.space)
        var draft = NativeEntryDraft(
            spaceID: fixture.space, date: fixture.disk.request.cutoff, inputLocaleIdentifier: "en_US")
        draft.note = marker
        draft.source = try .init(spaceID: fixture.space, id: #require(current.ledger.units.first).id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("7.25", currency: .eur)), read: current,
            deviceID: UUID(), instant: now)
        _ = try await fixture.disk.repository.commit(prepared.command, expectedBasis: current.basis, at: now)
        try await fixture.inputStores.entry.save(draft)
        let original = try await fixture.service.capture(spaceIDs: [fixture.space], at: now)
        let source = try #require(original.books.first?.source)
        let sibling = try siblingBook(owner: source.basis.principal)
        let evidence = try history(
            [source, sibling.source], archiveID: original.id, registry: fixture.registryRead.basis, at: now)
        let archive = try NativeDataArchive(
            capturedAt: now, books: original.books + [sibling], preferences: original.preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: [evidence]))
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registryRead, authority: .selectedBook(source.basis),
            names: ["Synthetic restored book", "Synthetic sibling book"])
        _ = try await fixture.registry.restore(review, at: now)
        let descriptor = try #require(review.destinations.first?.book)
        let siblingDescriptor = try #require(review.destinations.last?.book)
        let restoredSibling = try fixture.restoredSource(siblingDescriptor)
        let restored = try fixture.restoredSource(descriptor)
        let restoredRead = try await restored.repository.read(spaceID: descriptor.spaceID)
        let event = try #require(restoredRead.ledger.events.first { $0.content.note == marker })
        let target = LedgerEntityReference.event(.init(spaceID: descriptor.spaceID, id: event.id))
        let removal = try LedgerCommand(
            identity: .init(
                payloadDigest: "remove restored record",
                expectedRevisions: [.init(target: target, revision: event.metadata.revision)]),
            operations: [.trashEvents([event.id])], authorDeviceID: UUID())
        let trashed = try await restored.repository.commit(removal, expectedBasis: restoredRead.basis, at: now)
        let expiry = try #require(trashed.read.ledger.trash.first?.group.purgeAfter)
        let owner = try LocalIdentity(id: restoredRead.basis.principal, displayName: "Synthetic capture owner")
        let reopened = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: fixture.disk.directory), spaceID: descriptor.spaceID,
            localOwner: owner, clock: { expiry })
        let afterExpiry = NativeDataSnapshotBookSource(
            spaceID: descriptor.spaceID, repository: reopened, connectors: restored.connectors, inputs: restored.inputs)
        let registry = try await fixture.registry.read()
        let oldDelivery = try history([restoredRead], archiveID: UUID(), registry: registry.basis, at: now)
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { $0 == descriptor.spaceID ? afterExpiry : restoredSibling },
            preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: ExpiredCaptureHistory(previous: oldDelivery))
        let captured = try await service.capture(spaceIDs: [siblingDescriptor.spaceID, descriptor.spaceID], at: expiry)
        let bytes = try NativeDataArchiveCodec.encode(captured)
        #expect(try NativeDataArchiveCodec.encode(archive).range(of: Data(marker.utf8)) != nil)
        #expect(bytes.range(of: Data(marker.utf8)) == nil)
        let decoded = try NativeDataArchiveCodec.decode(bytes)
        let siblingCopy = try #require(decoded.books.first { $0.source.basis.spaceID == siblingDescriptor.spaceID })
        let consistentSibling = try #require(siblingCopy.importedSources.first)
        #expect(consistentSibling.source == sibling.source)
        let sharedFacts = try #require(consistentSibling.deliveryHistory.first?.facts)
        #expect(try #require(sharedFacts.first { $0.basis == source.basis }).ledger.events.isEmpty)
        #expect(sharedFacts.contains(sibling.source))
        #expect(siblingCopy.source.ledger.events.count == 1)
        let book = try #require(decoded.books.first { $0.source.basis.spaceID == descriptor.spaceID })
        let originalSource = try #require(book.importedSources.first)
        #expect(originalSource.archiveID == archive.id)
        #expect(originalSource.source.ledger.events.isEmpty)
        #expect(originalSource.source.ledger.accounts == source.ledger.accounts)
        #expect(originalSource.inputs.drafts.allSatisfy { $0.id != draft.id })
        #expect(originalSource.inputs.drafts == fixture.inputs.drafts)
        #expect(originalSource.deliveryHistory.first?.facts.first?.ledger.events.isEmpty == true)
        #expect(originalSource.deliveryHistory.first?.output == evidence.output)
        #expect(decoded.deliveryHistory.first?.facts.first?.ledger.events.isEmpty == true)
        #expect(decoded.deliveryHistory.first?.identity == oldDelivery.identity)
        #expect(book.source.ledger.execution.purgedEventIDs == [event.id])
        #expect(try await fixture.registry.importedSources(spaceID: descriptor.spaceID) == [originalSource])
    }

    private func siblingBook(owner: EntityID<LocalIdentity>) throws -> NativeDataBookSnapshot {
        let fixture = try NativeLedgerFixture()
        let start = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let ledger = try start.applying(
            fixture.command("surviving transfer", [.event(fixture.transfer())]), at: fixture.instant
        ).book
        let read = try FinancialEngineRead(
            ledger: ledger,
            basis: .init(
                spaceID: fixture.space, principal: owner, storeID: UUID(), storeGeneration: ledger.generation,
                accessRevision: .init(spaceID: fixture.space, generation: .initial)))
        return try .init(
            source: read, connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(
                    cancelledCommands: [], overview: .fresh(for: read))))
    }

    private func history(
        _ facts: [FinancialEngineRead], archiveID: UUID, registry: NativeLocalRegistryBasis, at instant: Date
    ) throws -> NativeDataDeliveryHistory {
        try .init(
            identity: .init(
                artifactID: UUID(), registry: registry, archiveID: archiveID, capturedAt: instant, revision: .initial),
            facts: facts, output: .init(kind: .protectedBackup, bytes: Data("synthetic delivery".utf8)),
            lifecycle: .init(state: .completed, attemptID: nil, unknownAttemptID: nil))
    }
}

private struct ExpiredCaptureHistory: NativeDataDeliveryHistoryReading {
    let previous: NativeDataDeliveryHistory

    func history(spaceIDs: [SpaceID], registry: NativeLocalRegistryRead) -> [NativeDataDeliveryHistory] { [previous] }
}
