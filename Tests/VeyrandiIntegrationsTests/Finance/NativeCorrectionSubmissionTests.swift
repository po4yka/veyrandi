import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

@MainActor
struct NativeCorrectionSubmissionTests {
    @Test func failedSaveCanAbandonOnlyItsExactReviewBeforeAFreshCorrection() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let original = try #require(fixture.session.financialRead)
        let account = try #require(original.ledger.accounts.first)
        let opening = try #require(original.ledger.openings.first)
        let command = try NativeAccountCorrection().prepare(
            source: .init(account: account, opening: opening, read: original),
            terms: .init(
                name: "Corrected", type: account.type, opening: Money("400", currency: .eur), date: fixture.day),
            deviceID: fixture.device, at: fixture.instant)
        let model = NativeCorrectionSubmission(ledger: fixture.session)
        #expect(await model.prepare(command, source: original, at: fixture.instant))
        fixture.fault.enabled.withLock { $0 = true }
        await model.submit(at: fixture.instant)
        #expect(!model.saved && model.failure == .save)
        #expect(model.pending?.command == command)
        #expect(fixture.session.pendingReviews.map(\.operationID) == [command.identity.operationID])
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == original)
        #expect(await model.reviewAgain())
        #expect(model.pending == nil)
        #expect(fixture.session.pendingReviews.isEmpty)
        fixture.fault.enabled.withLock { $0 = false }
        #expect(await fixture.session.commit(command, expectedBasis: original.basis, at: fixture.instant) == false)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == original)
        let current = try #require(fixture.session.financialRead)
        let next = try NativeAccountCorrection().prepare(
            source: .init(account: account, opening: opening, read: current),
            terms: .init(name: "Fresh", type: account.type, opening: Money("450", currency: .eur), date: fixture.day),
            deviceID: fixture.device, at: fixture.instant)
        #expect(next.identity.operationID != command.identity.operationID)
        #expect(await model.prepare(next, source: current, at: fixture.instant))
        await model.submit(at: fixture.instant)
        #expect(model.saved)
        let accepted = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(accepted.ledger.accounts.first?.name == "Fresh")
        let expectedMoney = try Money("450", currency: .eur)
        #expect(accepted.ledger.openings.first?.amount == expectedMoney)
        #expect(accepted.ledger.journal.filter { $0.command == next }.count == 1)
    }
    @Test func failedMetadataReviewRetainsOriginalMoneyAndCanBeCancelledBeforeNewFields() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let setup = try #require(fixture.session.financialRead)
        let unit = try #require(setup.ledger.units.first)
        let metadata = try RecordMetadata(spaceID: fixture.session.spaceID, createdAt: fixture.instant)
        let amount = try Money("12.50", currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.session.spaceID, id: component.id),
            unit: unit, amount: amount.negated())
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "accepted expense"), operations: [.event(event)],
            authorDeviceID: fixture.device)
        #expect(await fixture.session.commit(command, expectedBasis: setup.basis, at: fixture.instant))
        let source = try #require(fixture.session.financialRead)
        let accepted = try #require(source.ledger.events.first)
        var input = NativeRecordMetadataInput(
            original: accepted, component: .init(spaceID: fixture.session.spaceID, id: component.id))
        input.note = "Keep these raw fields"
        let correction = try NativeRecordMetadataPreparation.prepare(
            input, book: source.ledger, deviceID: fixture.device, at: fixture.instant)
        let model = NativeCorrectionSubmission(ledger: fixture.session)
        #expect(await model.prepare(correction, source: source, at: fixture.instant))
        fixture.fault.enabled.withLock { $0 = true }
        await model.submit(at: fixture.instant)
        #expect(model.failure == .save && model.pending?.command == correction)
        #expect(await model.reviewAgain())
        #expect(fixture.session.pendingReviews.isEmpty)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == source)
        var next = NativeRecordMetadataInput(original: accepted, component: input.component)
        next.note = input.note; next.excludedFromReports = input.excludedFromReports
        #expect(next.operationID != input.operationID)
        let replacement = try NativeRecordMetadataPreparation.prepare(
            next, book: source.ledger, deviceID: fixture.device, at: fixture.instant)
        fixture.fault.enabled.withLock { $0 = false }
        #expect(await model.prepare(replacement, source: source, at: fixture.instant))
        await model.submit(at: fixture.instant)
        #expect(model.saved)
        let current = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(current.ledger.events.count == 1)
        let corrected = current.ledger.events[0]
        #expect(corrected.id == accepted.id)
        #expect(corrected.components.map(\.id) == accepted.components.map(\.id))
        #expect(corrected.components.map(\.purpose) == accepted.components.map(\.purpose))
        #expect(corrected.components.map(\.amount) == accepted.components.map(\.amount))
        #expect(corrected.movements.map(\.id) == accepted.movements.map(\.id))
        #expect(corrected.movements.map(\.component) == accepted.movements.map(\.component))
        #expect(corrected.movements.map(\.accountUnit) == accepted.movements.map(\.accountUnit))
        #expect(corrected.movements.map(\.amount) == accepted.movements.map(\.amount))
        let correctedRevision = try accepted.metadata.revision.advanced()
        #expect(corrected.metadata.revision == correctedRevision)
        let balance = try current.ledger.balance(
            for: .init(spaceID: fixture.session.spaceID, id: unit.id), asOf: fixture.day)
        #expect(balance.basis == .anchored(try Money("487.50", currency: .eur)))
        #expect(current.ledger.events[0].content.note == "Keep these raw fields")
    }
    @Test func blockedActualReviewRemovalCannotClearTheOriginalIntent() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try #require(fixture.session.financialRead)
        let command = try correction(fixture, source: source)
        let writable = NativeCorrectionSubmission(ledger: fixture.session)
        #expect(await writable.prepare(command, source: source, at: fixture.instant))
        let restricted = try await restrictedSession(fixture)
        let model = NativeCorrectionSubmission(ledger: restricted)
        #expect(await model.prepare(command, source: source, at: fixture.instant))
        let original = model.pending
        #expect(await model.reviewAgain() == false)
        #expect(model.pending == original)
        #expect(model.failure == .unknownOutcome && !model.saved)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == source)
        #expect(await writable.reviewAgain())
        #expect(fixture.session.pendingReviews.isEmpty)
    }
    @Test func acceptedOriginalReceiptReconcilesAsSavedInsteadOfDiscarded() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try #require(fixture.session.financialRead)
        let command = try correction(fixture, source: source)
        let model = NativeCorrectionSubmission(ledger: fixture.session)
        #expect(await model.prepare(command, source: source, at: fixture.instant))
        let accepted = try await fixture.repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(await model.reviewAgain() == false)
        #expect(model.saved && model.failure == nil)
        #expect(fixture.session.pendingReviews.isEmpty)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == accepted.read)
        await model.submit(at: fixture.instant)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == accepted.read)
    }
    @Test func failedRetentionCannotDispatchAndOriginalRetentionCanBeRetried() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try #require(fixture.session.financialRead)
        let command = try correction(fixture, source: source)
        let restricted = try await restrictedSession(fixture)
        let model = NativeCorrectionSubmission(ledger: restricted)
        #expect(await model.prepare(command, source: source, at: fixture.instant) == false)
        #expect(model.pending?.command == command && !model.isRetained && model.retentionFailed)
        await model.submit(at: fixture.instant)
        #expect(!model.saved)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID) == source)
        let writable = NativeCorrectionSubmission(ledger: fixture.session)
        #expect(await writable.prepare(command, source: source, at: fixture.instant))
        let retry = Task { await model.retryRetention() }
        await waitUntilSubmitting(model)
        #expect(model.isSubmitting && model.retentionFailed)
        #expect(await retry.value)
        #expect(model.pending?.command == command && model.isRetained && !model.retentionFailed)
        #expect(await writable.reviewAgain())
    }
    @Test func firstRetentionIsNotAFailureWhileItRuns() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try #require(fixture.session.financialRead)
        let command = try correction(fixture, source: source)
        let model = NativeCorrectionSubmission(ledger: fixture.session)
        let review = Task { await model.prepare(command, source: source, at: fixture.instant) }
        await waitUntilSubmitting(model)
        #expect(model.isSubmitting && model.pending?.command == command)
        #expect(!model.isRetained && !model.retentionFailed)
        #expect(await review.value)
        #expect(model.isRetained && !model.retentionFailed)
        #expect(await model.reviewAgain())
        #expect(!model.isRetained && !model.retentionFailed)
    }
    private func waitUntilSubmitting(_ model: NativeCorrectionSubmission) async {
        for _ in 0..<10_000 where !model.isSubmitting { await Task.yield() }
    }
    private func correction(
        _ fixture: NativePlanningSubmissionFixture, source: FinancialEngineRead
    ) throws -> LedgerCommand {
        let account = try #require(source.ledger.accounts.first)
        let opening = try #require(source.ledger.openings.first)
        return try NativeAccountCorrection().prepare(
            source: .init(account: account, opening: opening, read: source),
            terms: .init(
                name: "Corrected", type: account.type, opening: Money("400", currency: .eur), date: fixture.day),
            deviceID: fixture.device, at: fixture.instant)
    }
    private func restrictedSession(_ fixture: NativePlanningSubmissionFixture) async throws -> NativeLedgerSession {
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: fixture.root.appending(path: "reviews.sqlite"), spaceID: fixture.session.spaceID,
            storageAllowsSave: false)
        let session = try NativeLedgerSession(
            repository: fixture.repository,
            draftStore: SwiftDataEntryDraftStore(
                storeURL: fixture.root.appending(path: "drafts.sqlite"), spaceID: fixture.session.spaceID),
            entryDefaultsStore: SwiftDataEntryDefaultsStore(storeURL: fixture.root.appending(path: "defaults.sqlite")),
            reviewStore: reviews,
            planningDraftStore: SwiftDataPlanningDraftStore(
                storeURL: fixture.root.appending(path: "planning.sqlite"), spaceID: fixture.session.spaceID),
            executor: SwiftDataReviewedCommandExecutor(ledger: fixture.repository, reviews: reviews),
            spaceID: fixture.session.spaceID, deviceID: fixture.device, now: Date.init)
        await session.load()
        return session
    }

}
