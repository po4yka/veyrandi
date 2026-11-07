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
