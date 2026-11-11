import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

enum EntryTestFailure: Error { case storage, acknowledgement, read }

actor EntryTestRepository: LedgerRepository {
    var book: LedgerBook
    private let owner: LocalIdentity
    private let storeID = UUID()
    var failAcknowledgement = false
    var failRead = false
    private var failReadAfterCommit = false
    var commands: [LedgerCommand] = []
    private var rejectBeforeAcceptance = false
    func rejectOriginalSave(_ value: Bool) { rejectBeforeAcceptance = value }
    init(_ book: LedgerBook) throws { self.book = book; owner = try .init(displayName: "Synthetic entry owner") }
    func setFailures(acknowledgement: Bool, read: Bool) {
        failAcknowledgement = acknowledgement
        // Inject loss at the actual post-save phase; the trusted pre-dispatch read must still succeed.
        failReadAfterCommit = acknowledgement && read
        failRead = read && !acknowledgement
    }
    func read(spaceID: SpaceID) throws -> FinancialEngineRead {
        guard !failRead else { throw EntryTestFailure.read }
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        return try engineRead()
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        commands.append(command)
        let current = try engineRead().basis
        guard expectedBasis.spaceID == current.spaceID,
            expectedBasis.principal == current.principal, expectedBasis.storeID == current.storeID,
            expectedBasis.accessRevision == current.accessRevision
        else { throw DomainValidationError.conflict }
        if book.journal.contains(where: { $0.command.identity.operationID == command.identity.operationID }) {
            return try .init(application: book.applying(command, at: instant), read: engineRead())
        }
        guard expectedBasis == (try engineRead()).basis else { throw DomainValidationError.conflict }
        guard !rejectBeforeAcceptance else { throw EntryTestFailure.storage }
        let result = try book.applying(command, at: instant)
        book = result.book
        if failAcknowledgement {
            failRead = failReadAfterCommit
            throw EntryTestFailure.acknowledgement
        }
        return try .init(application: result, read: engineRead())
    }
    private func engineRead() throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }
}

actor EntryTestDraftStore: NativeEntryDraftStore {
    var values: [UUID: NativeEntryDraft] = [:]
    var failing = false
    var failure: any Error = EntryTestFailure.storage
    private var blockNext = false
    private var heldWrite: CheckedContinuation<Void, Never>?
    private var waitingForWrite: CheckedContinuation<Void, Never>?
    func setFailure(_ value: Bool, error: any Error = EntryTestFailure.storage) { failing = value; failure = error }
    func read(spaceID: SpaceID) -> [NativeEntryDraft] { values.values.filter { $0.spaceID == spaceID } }
    func holdNextWrite() { blockNext = true }
    func waitUntilWriteIsHeld() async {
        if heldWrite != nil { return }
        await withCheckedContinuation { waitingForWrite = $0 }
    }
    func releaseWrite() { heldWrite?.resume(); heldWrite = nil }
    func save(_ draft: NativeEntryDraft) async throws {
        guard !failing else { throw failure }
        if blockNext {
            blockNext = false
            await withCheckedContinuation { continuation in
                heldWrite = continuation
                waitingForWrite?.resume(); waitingForWrite = nil
            }
        }
        values[draft.id] = draft
    }
    func remove(id: UUID, spaceID: SpaceID) throws {
        guard !failing else { throw EntryTestFailure.storage }
        guard values[id]?.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        values.removeValue(forKey: id)
    }
}

extension NativeEntrySessionTests {
    @Test func acceptedContextLinkRetriesWithoutPostingAnotherRecord() async throws {
        let (entry, _, drafts) = try await harness()
        let read = try #require(entry.ledger.financialRead)
        let store = OverviewContentTestStore()
        let content = NativeOverviewContentSession(
            store: store, scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
        await content.load()
        let initialDraft = try #require(entry.draft)
        let trip = try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic trip", kind: .trip, dates: .init(start: initialDraft.date, end: initialDraft.date),
                budget: Money("100", currency: .eur)))
        #expect(await content.saveTrip(trip, read: read))
        await entry.change { $0.overviewTripID = trip.id }
        let unaccepted = try #require(entry.draft)
        #expect(await content.linkAcceptedEntry(unaccepted, read: read) == false)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let acceptedDraft = try #require(entry.draft), acceptedRead = try #require(entry.ledger.financialRead)
        await store.setFailure(true)
        #expect(await content.linkAcceptedEntry(acceptedDraft, read: acceptedRead) == false)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).count == 1)
        await store.setFailure(false)
        #expect(await content.linkAcceptedEntry(acceptedDraft, read: acceptedRead))
        #expect(await content.linkAcceptedEntry(acceptedDraft, read: acceptedRead))
        let linked = try #require(content.value)
        #expect(await entry.finishOverviewLink(accepted: linked))
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
        #expect(entry.ledger.financialRead == acceptedRead)
        #expect(linked.trips.first?.linkedEventIDs == [acceptedDraft.eventID.rawValue])
    }

    @Test func acceptedContextEntryRetainsRecoveryUntilContextLinkAcknowledges() async throws {
        let (entry, _, drafts) = try await harness()
        let tripID = UUID()
        await entry.change { $0.overviewTripID = tripID }
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        let retained = await drafts.read(spaceID: entry.ledger.spaceID)
        #expect(retained.count == 1)
        #expect(retained.first?.overviewTripID == tripID)
    }

    @Test func acceptedPlanPaymentRetainsRecoveryUntilTheUserEndsIt() async throws {
        let (entry, _, drafts) = try await harness()
        let payment = NativeEntryPlanPayment(plan: UUID(), stage: .init())
        await entry.change { $0.planPayment = payment }
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).first?.planPayment == payment)
        #expect(await entry.abandonOverviewLink())
        #expect(entry.draft?.planPayment == nil)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
    }

    @Test func discardingAPlanPaymentThatWasAcceptedKeepsItsDraft() async throws {
        let (entry, repository, drafts) = try await harness()
        let payment = NativeEntryPlanPayment(plan: UUID(), stage: .init())
        await entry.change { $0.planPayment = payment }
        await repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.failure == .unresolved)
        await repository.setFailures(acknowledgement: false, read: false)
        #expect(await entry.discard() == false)
        #expect(entry.saved)
        #expect(entry.draft?.planPayment == payment)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).first?.planPayment == payment)
    }

    @Test func keepingAcceptedRecordWithoutTripRetriesCleanupAndClearsFailure() async throws {
        let (entry, _, drafts) = try await harness()
        let tripID = UUID()
        await entry.change { $0.overviewTripID = tripID }
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let accepted = entry.ledger.financialRead
        await drafts.setFailure(true)
        #expect(await entry.abandonOverviewLink() == false)
        #expect(entry.draft?.overviewTripID == tripID)
        #expect(entry.failure == .draftStorage)
        await drafts.setFailure(false)
        #expect(await entry.abandonOverviewLink())
        #expect(entry.draft?.overviewTripID == nil)
        #expect(entry.failure == nil)
        #expect(entry.ledger.financialRead == accepted)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
    }

    @Test func nativeInputPublishesSynchronouslyWhileOlderWriteIsHeld() async throws {
        let (entry, _, drafts) = try await harness()
        await entry.change { $0.amountText = "" }
        await drafts.holdNextWrite()
        entry.updateInput { $0.amountText = "12." }
        #expect(entry.draft?.amountText == "12.")
        await drafts.waitUntilWriteIsHeld()
        entry.updateInput { $0.amountText += "50" }
        #expect(entry.draft?.amountText == "12.50")
        await drafts.releaseWrite()
        #expect(await entry.pause())
        let retained = try #require(await drafts.read(spaceID: entry.ledger.spaceID).first)
        #expect(retained.amountText == "12.50")
        #expect(entry.draft == nil)
    }

    @Test func discardWaitsForOlderWriteAndCannotResurrectTheDraft() async throws {
        let (entry, _, drafts) = try await harness()
        await drafts.holdNextWrite()
        entry.updateInput { $0.amountText = "20.00" }
        await drafts.waitUntilWriteIsHeld()
        let discard = Task { @MainActor in await entry.discard() }
        await drafts.releaseWrite()
        #expect(await discard.value)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
        #expect(entry.draft == nil)
    }
}

actor EntryTestDefaultsStore: NativeEntryDefaultsStore {
    var value: NativeEntryDefaults
    var failing = false
    func failRead(_ value: Bool) { failing = value }
    init(_ value: NativeEntryDefaults) { self.value = value }
    func read() throws -> NativeEntryDefaults {
        guard !failing else { throw EntryTestFailure.read }
        return value
    }
    func save(_ value: NativeEntryDefaults, expectedRevision: Revision) throws -> NativeEntryDefaults {
        guard self.value.revision == expectedRevision else { throw DomainValidationError.conflict }
        self.value = try .init(
            mode: value.mode, defaultUnits: value.defaultUnits, revision: expectedRevision.advanced())
        return self.value
    }
}

typealias EntryHarness = (NativeEntrySession, EntryTestRepository, EntryTestDraftStore)

@MainActor
struct NativeEntrySessionTests {
    @Test func budgetReviewDoesNotInheritAnotherPausedCommandUnknownOutcome() async throws {
        let (entry, repository, _) = try await harness()
        await repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.ledger.failure == .unknownOutcome)
        #expect(await entry.pause())
        let review = NativeBudgetSubmission(ledger: entry.ledger)
        let prepared = try budgetReview(entry.ledger)
        #expect(review.prepare(prepared))
        #expect(review.failure == nil)
        #expect(review.canClose)
        #expect(review.pending == prepared)
        #expect(!review.saved)
    }

    @Test func budgetOwnUnknownReceiptSurvivesUnrelatedReadAndReplaysExactCommand() async throws {
        let (entry, repository, _) = try await harness()
        let review = NativeBudgetSubmission(ledger: entry.ledger)
        let prepared = try budgetReview(entry.ledger)
        #expect(review.prepare(prepared))
        await repository.setFailures(acknowledgement: true, read: true)
        await review.submit(at: Date())
        #expect(review.failure == .unknownOutcome)
        #expect(!review.canClose)
        #expect(!(await review.reviewAgain()))
        #expect(review.pending == prepared)
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.ledger.load()
        #expect(entry.ledger.failure == nil)
        #expect(review.failure == .unknownOutcome)
        #expect(!review.canClose)
        await review.submit(at: Date())
        #expect(review.saved)
        #expect(review.failure == nil)
        #expect(review.canClose)
        #expect(review.pending == prepared)
        #expect(entry.ledger.book?.planning.budgets.count == 1)
        #expect(entry.ledger.book?.journal.count == 2)
    }

    @Test func undoNoticeKeepsAnUnknownUndoUntilARetrySettlesIt() async throws {
        let (entry, repository, _) = try await harness()
        let created = NativeBudgetSubmission(ledger: entry.ledger)
        let prepared = try budgetReview(entry.ledger)
        #expect(created.prepare(prepared))
        await created.submit(at: Date())
        #expect(created.saved)
        let read = try #require(entry.ledger.financialRead)
        let receipt = try NativeBudgetUndo.afterSave(original: nil, budgetID: prepared.plan.budget.id, read: read)
        let notice = NativeBudgetUndoNotice()
        notice.post(receipt)
        let posted = notice.token
        notice.post(receipt)
        #expect(notice.token != posted, "An equal message is announced again.")
        await repository.setFailures(acknowledgement: true, read: true)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .unknownOutcome)
        #expect(notice.isUnresolved && !notice.canClose && notice.canRetry)
        notice.clear()
        notice.post(.allocationChanged)
        notice.post(receipt)
        #expect(notice.message == .unknownOutcome, "Neither a dismiss nor a newer write drops the unknown Undo.")
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.ledger.load()
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == nil && notice.undo == nil && notice.restoredCount == 1)
        let budget = try #require(entry.ledger.book?.planning.budgets.first { $0.budget.id == receipt.budgetID })
        #expect(budget.budget.metadata.state == .archived)
    }

    private func budgetReview(_ ledger: NativeLedgerSession) throws -> NativeBudgetPrepared {
        let read = try #require(ledger.financialRead)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        var input = NativeBudgetInput(spaceID: ledger.spaceID, anchor: day, horizonEnd: day)
        input.name = "Synthetic budget"; input.currency = .eur
        return try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("150", currency: .eur)),
            read: read, deviceID: ledger.deviceID, at: Date())
    }

    @Test func goalReviewDoesNotInheritAnotherPausedCommandUnknownOutcome() async throws {
        let (entry, repository, _) = try await harness()
        await repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.ledger.failure == .unknownOutcome)
        #expect(await entry.pause())
        let review = NativeGoalSubmission(ledger: entry.ledger)
        let prepared = try goalReview(entry.ledger)
        #expect(review.prepare(prepared))
        #expect(review.failure == nil)
        #expect(review.canClose)
        #expect(review.pending == prepared)
        #expect(!review.saved)
    }

    @Test func goalOwnUnknownReceiptSurvivesUnrelatedReadAndReplaysExactCommand() async throws {
        let (entry, repository, _) = try await harness()
        let review = NativeGoalSubmission(ledger: entry.ledger)
        let prepared = try goalReview(entry.ledger)
        #expect(review.prepare(prepared))
        await repository.setFailures(acknowledgement: true, read: true)
        await review.submit(at: Date())
        #expect(review.failure == .unknownOutcome)
        #expect(!review.canClose)
        #expect(!(await review.reviewAgain()))
        #expect(review.pending == prepared)
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.ledger.load()
        #expect(entry.ledger.failure == nil)
        #expect(review.failure == .unknownOutcome)
        #expect(!review.canClose)
        await review.submit(at: Date())
        #expect(review.saved)
        #expect(review.failure == nil)
        #expect(review.canClose)
        #expect(review.pending == prepared)
        #expect(entry.ledger.book?.planning.goals.count == 1)
        #expect(entry.ledger.book?.journal.count == 2)
    }

    @Test func assignmentOwnUnknownReceiptSurvivesReloadAndReplaysAfterMidnight() async throws {
        let (entry, repository, _) = try await harness()
        let owner = try goalReview(entry.ledger)
        #expect(await entry.ledger.commit(owner.command, expectedBasis: owner.expectedBasis, at: Date()))
        let review = NativeGoalAssignmentSubmission(ledger: entry.ledger)
        let prepared = try assignmentReview(entry.ledger)
        #expect(review.prepare(prepared))
        await repository.setFailures(acknowledgement: true, read: true)
        await review.submit(at: Date())
        #expect(review.failure == .unknownOutcome)
        #expect(!review.canClose)
        #expect(!(await review.reviewAgain()))
        #expect(review.pending == prepared)
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.ledger.load()
        #expect(entry.ledger.failure == nil)
        #expect(review.failure == .unknownOutcome)
        await review.submit(at: Date().addingTimeInterval(86_400))
        #expect(review.saved)
        #expect(review.canClose)
        #expect(review.failure == nil)
        #expect(review.pending == prepared)
        #expect(entry.ledger.book?.planning.allocations.count == 1)
        #expect(entry.ledger.book?.journal.count == 3)
    }

    @Test func assignmentDoesNotInheritAnotherCommandFailure() async throws {
        let (entry, repository, _) = try await harness()
        let owner = try goalReview(entry.ledger)
        #expect(await entry.ledger.commit(owner.command, expectedBasis: owner.expectedBasis, at: Date()))
        let prepared = try assignmentReview(entry.ledger)
        await repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.ledger.failure == .unknownOutcome)
        let review = NativeGoalAssignmentSubmission(ledger: entry.ledger)
        #expect(review.prepare(prepared))
        #expect(review.failure == nil)
        #expect(review.canClose)
        #expect(!review.saved)
    }

    private func assignmentReview(_ ledger: NativeLedgerSession) throws -> NativeGoalAssignmentPrepared {
        let read = try #require(ledger.financialRead)
        let goal = try #require(read.ledger.planning.goals.first)
        let target = try #require(read.ledger.planning.targets.first { $0.id == goal.target.id })
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let parts = calendar.dateComponents([.year, .month, .day], from: Date())
        let day = try FinancialDate(year: #require(parts.year), month: #require(parts.month), day: #require(parts.day))
        var input = try NativeGoalAssignmentInput(
            goal: .init(goal: goal, target: target), cutoff: day, timeZoneIdentifier: "UTC")
        input.source = .pool
        return try NativeGoalAssignmentPreparation.prepare(
            input, amount: Money("100", currency: .eur),
            read: read, deviceID: ledger.deviceID, at: Date())
    }

    private func goalReview(_ ledger: NativeLedgerSession) throws -> NativeGoalPrepared {
        let read = try #require(ledger.financialRead)
        var input = NativeGoalInput(spaceID: ledger.spaceID)
        input.name = "Synthetic goal"; input.currency = .eur
        return try NativeGoalPreparation.prepare(
            input, amount: Money("300", currency: .eur),
            read: read, deviceID: ledger.deviceID, at: Date())
    }

    func harness(useReadFailureStore: Bool = false) async throws -> EntryHarness {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: date),
            spaceID: space, deviceID: UUID(), instant: instant)
        let book = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(book), drafts = EntryTestDraftStore()
        let defaults = EntryTestDefaultsStore(try .init(defaultUnits: [.init(spaceID: space, id: setup.unitID)]))
        let reviews = NativeTestReviewStore()
        let draftStore: any NativeEntryDraftStore
        if useReadFailureStore { draftStore = EntryReadFailureStore(base: drafts) } else { draftStore = drafts }
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: draftStore,
            entryDefaultsStore: defaults,
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID())
        await ledger.load()
        let entry = NativeEntrySession(ledger: ledger)
        await entry.loadDrafts()
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        await entry.change {
            $0.amountText = "12.50"; $0.note = "Retained"
        }
        return (entry, repository, drafts)
    }

    @Test func draftFailureStopsBeforeFinancialAcceptance() async throws {
        let (entry, repository, drafts) = try await harness()
        await drafts.setFailure(true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(await repository.commands.isEmpty)
        #expect(entry.draft?.amountText == "12.50")
        #expect(entry.failure == .draftStorage)
        #expect(!entry.saved)
    }

    @Test func lostAcknowledgementPublishesOriginalReceipt() async throws {
        let (entry, repository, _) = try await harness()
        await repository.setFailures(acknowledgement: true, read: false)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        #expect(entry.ledger.book?.events.count == 1)
        #expect(entry.draft?.prepared != nil)
    }

    @Test func unknownOutcomeLocksChangedPayloadUntilReceiptLookup() async throws {
        let (entry, repository, drafts) = try await harness()
        await repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prepared = try #require(entry.draft?.prepared)
        #expect(entry.failure == .unresolved)
        await entry.change { $0.amountText = "99" }
        #expect(entry.draft?.amountText == "12.50")
        #expect(await entry.discard() == false)
        let retained = try #require(await drafts.read(spaceID: entry.ledger.spaceID).first)
        #expect(retained.prepared == prepared)
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.reviewAgain()
        #expect(entry.saved)
        #expect(await repository.commands.count == 1)
    }

    /// Two forms edit one record. The second save finds the newer version and offers the choice.
    private func conflictingEdit() async throws -> (NativeEntrySession, LedgerEvent) {
        let (entry, _, _) = try await harness()
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let event = try #require(entry.ledger.book?.events.first)
        await entry.beginEdit(event, locale: .init(identifier: "en_US"))
        let other = NativeEntrySession(ledger: entry.ledger)
        await other.beginEdit(event, locale: .init(identifier: "en_US"))
        await other.save(amounts: .init(amount: try Money("20", currency: .eur)))
        #expect(other.saved)
        await entry.save(amounts: .init(amount: try Money("30", currency: .eur)))
        #expect(!entry.saved)
        let newer = try #require(entry.editConflict)
        #expect(newer.id == event.id)
        return (entry, newer)
    }

    @Test func onlyAPersonSaveCountsAsJustSaved() async throws {
        let (entry, _, _) = try await harness()
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.ledger.lastChange == .save)
        #expect(entry.ledger.justSaved)
        await entry.ledger.load()
        #expect(entry.ledger.lastChange == .reload)
        #expect(!entry.ledger.justSaved)
    }

    @Test func waitingToSyncFollowsTheLatestSyncStatus() async throws {
        let (entry, _, _) = try await harness()
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let id = try #require(entry.ledger.book?.events.first?.id)
        #expect(entry.ledger.waitingToSync.isEmpty)
        entry.ledger.setWaitingToSync([id])
        #expect(entry.ledger.waitingToSync == [id])
        entry.ledger.setWaitingToSync([])
        #expect(entry.ledger.waitingToSync.isEmpty)
    }

    @Test func keepMineSavesTheEditOverTheNewerVersion() async throws {
        let (entry, _) = try await conflictingEdit()
        await entry.keepMine(amounts: .init(amount: try Money("30", currency: .eur)))
        #expect(entry.saved)
        #expect(entry.editConflict == nil)
        let amount = entry.ledger.book?.events.first?.components.first?.amount
        #expect(amount == Money(try ExactDecimal("30"), currency: .eur))
    }

    @Test func keepTheOtherChangeDiscardsTheEditAndKeepsTheNewerVersion() async throws {
        let (entry, newer) = try await conflictingEdit()
        #expect(await entry.discard())
        #expect(entry.draft == nil)
        #expect(entry.ledger.book?.events.first == newer)
    }

    @Test func pauseKeepsIncompleteInputAndLocaleScopedToBook() async throws {
        let (entry, _, drafts) = try await harness()
        await entry.change { $0.amountText = "12." }
        #expect(await entry.pause())
        #expect(entry.draft == nil)
        let retained = try #require(await drafts.read(spaceID: entry.ledger.spaceID).first)
        #expect(retained.amountText == "12.")
        #expect(retained.inputLocaleIdentifier == "en_US")
        await entry.resume(retained)
        #expect(entry.draft == retained)
        let foreign = NativeEntryDraft(spaceID: SpaceID(), date: retained.date)
        await entry.resume(foreign)
        #expect(entry.draft == retained)
    }
}

extension NativeEntrySessionTests {
    @Test func unassignedPreferenceDoesNotSelectFirstAccount() async throws {
        let (entry, _, _) = try await harness()
        let store = entry.ledger.entryDefaultsStore
        let current = try await store.read()
        _ = try await store.save(.init(mode: .fullForm, revision: current.revision), expectedRevision: current.revision)
        let date = try #require(entry.draft?.date)
        #expect(await entry.discard())
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.source == nil)
    }
}

extension NativeEntrySessionTests {
    @Test func templateWaitsForCurrentPreferencesAndCanRetryWithoutLosingItsSelection() async throws {
        let (entry, repository, _) = try await harness()
        let date = try #require(entry.draft?.date)
        #expect(await entry.discard())
        let read = try #require(entry.ledger.financialRead)
        let template = try EntryTemplate(
            metadata: .init(spaceID: read.ledger.spaceID, createdAt: Date()), name: "Named EUR",
            currency: .eur, candidate: .init(purpose: .expense, amount: Money("12.30", currency: .eur)))
        let command = try NativeTemplatePreparation.prepare(
            template, read: read, deviceID: entry.ledger.deviceID, at: Date(), operationID: UUID())
        _ = try await repository.commit(command, expectedBasis: read.basis, at: Date())
        await entry.ledger.load()
        let book = try #require(entry.ledger.book)
        let selected = try #require(book.catalog.templates.first)
        let store = try #require(entry.ledger.entryDefaultsStore as? EntryTestDefaultsStore)
        await store.failRead(true)
        await entry.startTemplate(selected, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.defaultsUnavailable)
        #expect(entry.ledger.book == book)
        try #require(entry.draft == nil)
        await store.failRead(false)
        await entry.startTemplate(selected, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.namedTemplate == selected)
        #expect(entry.draft?.amountText == "12.30")
        #expect(entry.draft?.source != nil)
        #expect(entry.ledger.book == book)
    }

    @Test func defaultsReadFailurePreservesExistingInputAndManualChoice() async throws {
        let (entry, _, _) = try await harness()
        let original = try #require(entry.draft)
        let store = try #require(entry.ledger.entryDefaultsStore as? EntryTestDefaultsStore)
        await store.failRead(true)
        #expect(await entry.loadDefaults() == false)
        #expect(entry.defaultsUnavailable)
        #expect(entry.draft == original)
        #expect(await entry.discard())
        await entry.start(date: original.date, locale: .init(identifier: "en_US"))
        #expect(entry.draft != nil)
        #expect(entry.draft?.source == nil)
        #expect(entry.draft?.amountText.isEmpty == true)
    }

    @Test func explicitAmountFirstPresentationDoesNotAcceptARecord() async throws {
        let (entry, repository, _) = try await harness()
        let date = try #require(entry.draft?.date)
        #expect(await entry.discard())
        await entry.start(date: date, locale: .init(identifier: "en_US"), mode: .amountFirst)
        #expect(entry.inputMode == .amountFirst)
        #expect(entry.draft?.source != nil)
        #expect(entry.draft?.amountText.isEmpty == true)
        #expect(await repository.commands.isEmpty)
    }
}

extension NativeEntrySessionTests {
    @Test(arguments: [Currency.eur, Currency.usd])
    func repeatRespectsConfiguredUnitWithoutRelabelingOriginalCurrency(currency: Currency) async throws {
        let (entry, repository, _) = try await harness()
        let date = try #require(entry.draft?.date)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prior = try #require(entry.ledger.book)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Configured", type: .cash, opening: Money("0", currency: currency), date: date),
            spaceID: prior.spaceID, deviceID: entry.ledger.deviceID, instant: Date())
        _ = try await repository.commit(
            command, expectedBasis: try #require(entry.ledger.financialRead).basis, at: Date())
        await entry.ledger.load()
        let book = try #require(entry.ledger.book)
        let store = entry.ledger.entryDefaultsStore
        let preference = try await store.read()
        let selected = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: setup.unitID)
        _ = try await store.save(
            .init(defaultUnits: [selected], revision: preference.revision), expectedRevision: preference.revision)
        let operation = try #require(NativeEntryRecentOperation.recent(in: book, asOf: date).first)
        let before = book
        await entry.repeatRecent(operation, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.source == (currency == .eur ? selected : nil))
        #expect(entry.draft?.amountText == "12.50")
        #expect(entry.draft?.repeatedEvent?.components.first?.amount.currency == .eur)
        #expect(entry.draft?.prepared == nil)
        #expect(entry.ledger.book == before)
    }

    @Test func repeatDefaultsReadFailureKeepsExplicitOriginalSource() async throws {
        let (entry, _, _) = try await harness()
        let date = try #require(entry.draft?.date)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let book = try #require(entry.ledger.book)
        let operation = try #require(NativeEntryRecentOperation.recent(in: book, asOf: date).first)
        let store = try #require(entry.ledger.entryDefaultsStore as? EntryTestDefaultsStore)
        await store.failRead(true)
        await entry.repeatRecent(operation, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.defaultsUnavailable)
        #expect(entry.draft?.source?.id == operation.source.id)
        #expect(entry.draft?.repeatedEvent == operation.event)
        #expect(entry.draft?.prepared == nil)
        #expect(entry.ledger.book == book)
    }

    @Test func repeatCannotDefaultTransferToItsDestination() async throws {
        let (entry, repository, _) = try await harness()
        let date = try #require(entry.draft?.date)
        let initial = try #require(entry.ledger.book)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Destination", type: .cash, opening: Money("0", currency: .eur), date: date),
            spaceID: initial.spaceID, deviceID: entry.ledger.deviceID, instant: Date())
        _ = try await repository.commit(
            command, expectedBasis: try #require(entry.ledger.financialRead).basis, at: Date())
        await entry.ledger.load()
        let destination = ScopedReference<AccountUnit>(spaceID: initial.spaceID, id: setup.unitID)
        await entry.change {
            $0.kind = .transfer; $0.destination = destination
        }
        await entry.save(amounts: .init(amount: try Money("100", currency: .eur), fee: try Money("2", currency: .eur)))
        #expect(entry.saved)
        let book = try #require(entry.ledger.book)
        let store = entry.ledger.entryDefaultsStore
        let preference = try await store.read()
        _ = try await store.save(
            .init(defaultUnits: [destination], revision: preference.revision), expectedRevision: preference.revision)
        let operation = try #require(NativeEntryRecentOperation.recent(in: book, asOf: date).first)
        await entry.repeatRecent(operation, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.source == nil)
        #expect(entry.draft?.destination == destination)
        #expect(entry.draft?.repeatedEvent == operation.event)
        #expect(entry.ledger.book == book)
    }
}

extension NativeEntrySessionTests {
    @Test func confirmedDiscardRemovesExactUnacceptedReviewAndRawDraft() async throws {
        let (entry, repository, drafts) = try await harness()
        await repository.rejectOriginalSave(true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prepared = try #require(entry.draft?.prepared)
        #expect(!entry.saved)
        #expect(entry.ledger.pendingReviews.map(\.command) == [prepared.command])
        #expect(entry.ledger.book?.events.isEmpty == true)
        #expect(await entry.discard())
        #expect(entry.draft == nil)
        #expect(entry.ledger.pendingReviews.isEmpty)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
        await entry.ledger.load()
        #expect(entry.ledger.pendingReviews.isEmpty)
        #expect(entry.ledger.book?.events.isEmpty == true)
        #expect(await repository.commands.count == 1)
    }

    @Test func freshReviewAbandonsPreviousCommandBeforeChangingItsIdentity() async throws {
        let (entry, repository, drafts) = try await harness()
        await repository.rejectOriginalSave(true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prepared = try #require(entry.draft?.prepared)
        #expect(entry.ledger.pendingReviews.map(\.command) == [prepared.command])
        await entry.reviewAgain()
        #expect(entry.draft?.prepared == nil)
        #expect(entry.draft?.operationID != prepared.command.identity.operationID)
        #expect(entry.draft?.amountText == "12.50")
        #expect(entry.ledger.pendingReviews.isEmpty)
        let raw = try #require(await drafts.read(spaceID: entry.ledger.spaceID).first)
        #expect(raw == entry.draft)
        await repository.rejectOriginalSave(false)
        await entry.change { $0.amountText = "20" }
        await entry.save(amounts: .init(amount: try Money("20", currency: .eur)))
        #expect(entry.saved)
        #expect(entry.ledger.book?.events.count == 1)
        #expect(entry.ledger.pendingReviews.isEmpty)
    }
}

extension NativeEntrySessionTests {
    @Test func planningFreshReviewAbandonsItsExactUnacceptedQueueItem() async throws {
        let (entry, repository, _) = try await harness()
        let review = NativeBudgetSubmission(ledger: entry.ledger)
        let prepared = try budgetReview(entry.ledger)
        #expect(review.prepare(prepared))
        await repository.rejectOriginalSave(true)
        await review.submit(at: Date())
        #expect(!review.saved)
        #expect(entry.ledger.pendingReviews.map(\.command) == [prepared.command])
        #expect(await review.reviewAgain())
        #expect(review.pending == nil)
        #expect(entry.ledger.pendingReviews.isEmpty)
        await entry.ledger.load()
        #expect(entry.ledger.pendingReviews.isEmpty)
        #expect(entry.ledger.book?.planning.budgets.isEmpty == true)
    }
}

/// Entry rules do not claim Planning durability; its real SwiftData boundary has separate tests.
actor EntryReadonlyPlanningStore: NativePlanningDraftStore {
    func read(spaceID: SpaceID) async throws -> [NativePlanningDraft] { [] }
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
        throw DomainValidationError.invalidState("planning writes unavailable in this entry fixture")
    }
    func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
        throw DomainValidationError.invalidState("planning writes unavailable in this entry fixture")
    }
}

/// Fails the family read while keeping exact new-ID writes operational.
/// This seam exercises session recovery; it does not claim a real disk failure.
private actor EntryReadFailureStore: NativeEntryDraftStore {
    let base: EntryTestDraftStore
    private var readsFail = false
    init(base: EntryTestDraftStore) { self.base = base }
    func failReads(_ value: Bool) { readsFail = value }
    func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] {
        guard !readsFail else { throw EntryTestFailure.read }
        return await base.read(spaceID: spaceID)
    }
    func save(_ draft: NativeEntryDraft) async throws { try await base.save(draft) }
    func remove(id: UUID, spaceID: SpaceID) async throws { try await base.remove(id: id, spaceID: spaceID) }
}

extension NativeEntrySessionTests {
    @Test(arguments: [NativeEntryMode.chooseMethod, .amountFirst, .fullForm])
    func failedDraftReadBlocksEveryNewEntryModeUntilSuccessfulRetry(mode: NativeEntryMode) async throws {
        let (entry, repository, drafts) = try await harness(useReadFailureStore: true)
        let date = try #require(entry.draft?.date)
        #expect(await entry.discard())
        let storage = try #require(entry.ledger.draftStore as? EntryReadFailureStore)
        let originalBook = entry.ledger.book
        await storage.failReads(true)
        await entry.loadDrafts()
        #expect(entry.failure == .draftStorage)
        await entry.start(date: date, locale: .init(identifier: "en_US"), mode: mode)
        #expect(entry.draft == nil)
        #expect(entry.failure == .draftStorage)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
        #expect(entry.ledger.book == originalBook)
        #expect(await repository.commands.isEmpty)
        await storage.failReads(false)
        await entry.loadDrafts()
        await entry.start(date: date, locale: .init(identifier: "en_US"), mode: mode)
        #expect(entry.draft?.amountText.isEmpty == true)
        #expect(entry.inputMode == mode)
        #expect(entry.failure == nil)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).count == 1)
    }

    @Test func failedDraftReadCannotBeClearedByRepeatingRecentIntoANewDraft() async throws {
        let (entry, repository, drafts) = try await harness(useReadFailureStore: true)
        let date = try #require(entry.draft?.date)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        let original = try #require(entry.draft)
        let originalBook = try #require(entry.ledger.book)
        let recent = try #require(NativeEntryRecentOperation.recent(in: originalBook, asOf: date).first)
        let storage = try #require(entry.ledger.draftStore as? EntryReadFailureStore)
        await storage.failReads(true)
        await entry.loadDrafts()
        await entry.repeatRecent(recent, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft == original)
        #expect(entry.saved)
        #expect(entry.failure == .draftStorage)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
        #expect(entry.ledger.book == originalBook)
        #expect(await repository.commands.count == 1)
        await storage.failReads(false)
        await entry.loadDrafts()
        await entry.repeatRecent(recent, date: date, locale: .init(identifier: "en_US"))
        #expect(!entry.saved)
        #expect(entry.draft?.repeatedEvent == recent.event)
        #expect(entry.draft?.prepared == nil)
        #expect(entry.failure == nil)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).count == 1)
        #expect(entry.ledger.book == originalBook)
        #expect(await repository.commands.count == 1)
    }
}
