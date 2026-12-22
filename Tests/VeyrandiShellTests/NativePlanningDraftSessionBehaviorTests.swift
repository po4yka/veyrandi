import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativePlanningDraftSessionBehaviorTests {
    @Test("A failed draft list read reports storage only while no draft is open")
    func loadDraftsFailure() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        await fixture.store.setFailure(read: true)
        await fixture.session.loadDrafts()
        #expect(fixture.session.failure == .storage && fixture.session.retained.isEmpty)
        await fixture.store.setFailure()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        await fixture.store.setFailure(read: true)
        await fixture.session.loadDrafts()
        #expect(fixture.session.failure == nil)
    }

    @Test("Start opens one draft, needs a ledger read, and reports a failed first save")
    func startRefusals() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        #expect(!(await fixture.session.start(content: fixture.content, locale: englishLocale)))
        #expect(try await fixture.store.read(spaceID: fixture.ledger.spaceID).count == 1)
        let failing = try await DraftBehaviorFixture.make()
        await failing.store.setFailure(save: true)
        #expect(!(await failing.session.start(content: failing.content, locale: englishLocale)))
        #expect(failing.session.failure == .storage && !failing.session.busy)
        #expect(try await failing.store.read(spaceID: failing.ledger.spaceID).isEmpty)
        let unloaded = try await DraftBehaviorFixture.make(load: false)
        #expect(!(await unloaded.session.start(content: unloaded.content, locale: englishLocale)))
        #expect(unloaded.session.draft == nil)
    }

    @Test("A form whose first draft write failed keeps its latest input and can still be saved")
    func failedStartRecovers() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        let prepared = try fixture.prepare(limit: "35")
        let source = try fixture.source()
        #expect(!fixture.session.canPause)
        await fixture.store.setFailure(save: true)
        #expect(!(await fixture.session.start(content: fixture.content, locale: englishLocale)))
        #expect(!(await fixture.session.stage(prepared.command, expectedBasis: source, at: fixture.instant)))
        #expect(fixture.session.failure == .storage && fixture.session.canPause)
        await fixture.store.setFailure()
        let latest = NativePlanningDraftContent.budget(fixture.input, limitText: "35", capText: "")
        fixture.session.updateInput(latest)
        #expect(await fixture.session.stage(prepared.command, expectedBasis: source, at: fixture.instant))
        #expect(try await fixture.store.read(spaceID: fixture.ledger.spaceID).map(\.content) == [latest])
        #expect(try await fixture.lookupReview(prepared)?.command == prepared.command)
    }

    @Test("Save draft writes the latest input after the first write failed; discard forgets it")
    func failedStartPausesOrDiscards() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        await fixture.store.setFailure(save: true)
        #expect(!(await fixture.session.start(content: fixture.content, locale: englishLocale)))
        await fixture.store.setFailure()
        let latest = NativePlanningDraftContent.budget(fixture.input, limitText: "35", capText: "")
        fixture.session.updateInput(latest)
        #expect(await fixture.session.pause())
        #expect(fixture.session.retained.map(\.content) == [latest])
        await fixture.store.setFailure(save: true)
        #expect(!(await fixture.session.start(content: fixture.content, locale: englishLocale)))
        #expect(await fixture.session.discard())
        #expect(!fixture.session.canPause)
    }

    @Test("Edits during a running write coalesce into the latest raw input")
    func inputWritesCoalesce() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        var first = fixture.input, second = fixture.input
        first.name = "Groceries draft"; second.name = "Groceries and home"
        await fixture.store.holdNextSave()
        fixture.session.updateInput(.budget(first, limitText: "30", capText: ""))
        while await fixture.store.heldSaves == 0 { await Task.yield() }
        fixture.session.updateInput(.budget(second, limitText: "35", capText: ""))
        #expect(fixture.session.draft?.content == .budget(second, limitText: "35", capText: ""))
        await fixture.store.releaseSave()
        #expect(await fixture.session.pause())
        let stored = try #require(try await fixture.store.read(spaceID: fixture.ledger.spaceID).first)
        #expect(stored.content == .budget(second, limitText: "35", capText: ""))
        #expect(stored.revision == Revision(3))
        #expect(fixture.session.retained == [stored])
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test("A failed input write reports storage, and Stage then retains no review")
    func failedInputWriteBlocksStage() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        await fixture.store.setFailure(save: true)
        var edited = fixture.input
        edited.name = "Edited budget"
        fixture.session.updateInput(.budget(edited, limitText: "20", capText: ""))
        let prepared = try fixture.prepare(limit: "20")
        #expect(
            !(await fixture.session.stage(prepared.command, expectedBasis: try fixture.source(), at: fixture.instant)))
        #expect(fixture.session.failure == .storage && fixture.session.review == nil)
        #expect(try await fixture.lookupReview(prepared) == nil)
    }

    @Test("Stage refuses a missing draft, a changed command, or another origin; a staged draft ignores edits")
    func stageGuards() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        let prepared = try fixture.prepare(limit: "20")
        let source = try fixture.source()
        #expect(!(await fixture.session.stage(prepared.command, expectedBasis: source, at: fixture.instant)))
        #expect(fixture.session.failure == .changedSource)
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        #expect(await fixture.session.stage(prepared.command, expectedBasis: source, at: fixture.instant))
        let staged = fixture.session.draft
        var edited = fixture.input
        edited.name = "After review"
        fixture.session.updateInput(.budget(edited, limitText: "99", capText: ""))
        #expect(fixture.session.draft == staged)
        let later = fixture.instant.addingTimeInterval(1)
        let changed = try fixture.prepare(limit: "21", at: later)
        #expect(!(await fixture.session.stage(changed.command, expectedBasis: source, at: later)))
        #expect(fixture.session.failure == .changedSource)
        let foreign = try CalculationReadBasis(
            spaceID: source.spaceID, principal: .init(), storeID: source.storeID,
            storeGeneration: source.storeGeneration, accessRevision: source.accessRevision)
        #expect(!(await fixture.session.stage(prepared.command, expectedBasis: foreign, at: fixture.instant)))
        #expect(fixture.session.failure == .changedSource)
        #expect(try await fixture.lookupReview(prepared)?.command == prepared.command)
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test("A review store failure is storage; a newer book is a changed source")
    func stageRetentionFailures() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        let prepared = try fixture.prepare(limit: "20")
        await fixture.reviews.failRetention()
        #expect(
            !(await fixture.session.stage(prepared.command, expectedBasis: try fixture.source(), at: fixture.instant)))
        #expect(fixture.session.failure == .storage && fixture.session.review == nil)
        let moved = try await DraftBehaviorFixture.make()
        #expect(await moved.session.start(content: moved.content, locale: englishLocale))
        let stale = try moved.prepare(limit: "20")
        try await moved.commitOtherBudget()
        #expect(!(await moved.session.stage(stale.command, expectedBasis: stale.expectedBasis, at: moved.instant)))
        #expect(moved.session.failure == .changedSource)
        #expect(try await moved.lookupReview(stale) == nil)
    }

    @Test("Pause writes the missing pointer of a retained review, or keeps the draft on storage failure")
    func pauseRetriesPointer() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(!(await fixture.session.pause()))
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        let prepared = try fixture.prepare(limit: "20")
        await fixture.store.setFailure(save: true)
        #expect(
            !(await fixture.session.stage(prepared.command, expectedBasis: try fixture.source(), at: fixture.instant)))
        #expect(!(await fixture.session.pause()))
        #expect(fixture.session.failure == .storage && fixture.session.draft != nil)
        await fixture.store.setFailure()
        #expect(await fixture.session.pause())
        #expect(fixture.session.draft == nil && fixture.session.failure == nil)
        let raw = try #require(try await fixture.store.read(spaceID: fixture.ledger.spaceID).first)
        #expect(raw.preparedReference?.operationID == prepared.command.identity.operationID)
        #expect(raw.preparedReference?.payloadDigest == prepared.command.identity.payloadDigest)
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test("Resume of a draft whose review lost its pointer writes the pointer again")
    func resumeRestoresPointer() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        let prepared = try fixture.prepare(limit: "20")
        await fixture.store.setFailure(save: true)
        #expect(
            !(await fixture.session.stage(prepared.command, expectedBasis: try fixture.source(), at: fixture.instant)))
        await fixture.store.setFailure()
        let raw = try #require(try await fixture.store.read(spaceID: fixture.ledger.spaceID).first)
        #expect(raw.preparedReference == nil)
        let reopened = NativePlanningDraftSession(ledger: fixture.ledger)
        await reopened.resume(raw)
        #expect(reopened.failure == nil)
        #expect(reopened.review?.command == prepared.command)
        let stored = try #require(try await fixture.store.read(spaceID: fixture.ledger.spaceID).first)
        #expect(stored.preparedReference?.operationID == prepared.command.identity.operationID)
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test("Resume reports a removed draft, an unreadable ledger, or an unreadable draft store")
    func resumeFailures() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        let value = try #require(fixture.session.draft)
        await fixture.session.resume(value)
        #expect(fixture.session.draft == value && fixture.session.failure == nil)
        await fixture.store.setFailure(read: true)
        let unreadableStore = NativePlanningDraftSession(ledger: fixture.ledger)
        await unreadableStore.resume(value)
        #expect(unreadableStore.failure == .storage)
        await fixture.store.setFailure()
        #expect(await fixture.session.discard())
        let removed = NativePlanningDraftSession(ledger: fixture.ledger)
        await removed.resume(value)
        #expect(removed.failure == .changedSource && removed.review == nil)
        await fixture.repository.setFailRead(true)
        let unreadableLedger = NativePlanningDraftSession(ledger: fixture.ledger)
        await unreadableLedger.resume(value)
        #expect(unreadableLedger.failure == .unresolved)
    }

    @Test(
        "Discard removes a plain draft, abandons a staged review, removes a lost review only after the receipt check"
    )
    func discardPaths() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        #expect(await fixture.session.discard())
        #expect(await fixture.session.start(content: fixture.content, locale: englishLocale))
        #expect(await fixture.session.discard())
        #expect(fixture.session.draft == nil && fixture.session.failure == nil)
        #expect(try await fixture.store.read(spaceID: fixture.ledger.spaceID).isEmpty)

        let staged = try await DraftBehaviorFixture.make()
        let prepared = try await staged.stage(limit: "20")
        #expect(await staged.session.discard())
        #expect(try await staged.lookupReview(prepared) == nil)
        #expect(try await staged.store.read(spaceID: staged.ledger.spaceID).isEmpty)
        #expect(await staged.repository.dispatchCount() == 0)

        let orphan = try await DraftBehaviorFixture.make()
        let review = try await orphan.stage(limit: "20")
        let raw = try #require(orphan.session.draft)
        let retained = try #require(try await orphan.lookupReview(review))
        try await orphan.reviews.discardForUITest(retained, current: try #require(orphan.ledger.financialRead))
        let reopened = NativePlanningDraftSession(ledger: orphan.ledger)
        await reopened.resume(raw)
        #expect(reopened.failure == .unresolved)
        await orphan.repository.setFailRead(true)
        #expect(!(await reopened.discard()))
        #expect(reopened.failure == .unresolved)
        #expect(try await orphan.store.read(spaceID: orphan.ledger.spaceID).count == 1)
        await orphan.repository.setFailRead(false)
        #expect(await reopened.discard())
        #expect(reopened.draft == nil && reopened.failure == nil)
        #expect(try await orphan.store.read(spaceID: orphan.ledger.spaceID).isEmpty)
        #expect(await orphan.repository.dispatchCount() == 0)
    }

    @Test("A draft that the store never accepted, or accepted in an older form, can still be discarded")
    func discardWithoutStoredDraft() async throws {
        let failing = try await DraftBehaviorFixture.make()
        await failing.store.setFailure(save: true)
        #expect(!(await failing.session.start(content: failing.content, locale: englishLocale)))
        #expect(failing.session.draft == nil)
        await failing.store.setFailure()
        #expect(await failing.session.discard())

        let ahead = try await DraftBehaviorFixture.make()
        #expect(await ahead.session.start(content: ahead.content, locale: englishLocale))
        await ahead.store.setFailure(save: true)
        ahead.session.updateInput(.budget(ahead.input, limitText: "30", capText: ""))
        #expect(!(await ahead.session.pause()))
        #expect(ahead.session.failure == .storage)
        await ahead.store.setFailure()
        #expect(await ahead.session.discard())
        #expect(ahead.session.draft == nil && ahead.session.failure == nil)
        #expect(try await ahead.store.read(spaceID: ahead.ledger.spaceID).isEmpty)
    }

    @Test("A command that was never retained is cleared for a new review; a retained one is abandoned")
    func reviewAgainWithoutRetainedCommand() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        let unstaged = NativePlanningSubmission<NativeBudgetPrepared>(ledger: fixture.ledger)
        #expect(unstaged.prepare(try fixture.prepare(limit: "20")))
        #expect(await unstaged.reviewAgain())
        #expect(unstaged.pending == nil && unstaged.failure == nil && !unstaged.saved)

        let prepared = try await fixture.stage(limit: "20")
        let staged = NativePlanningSubmission<NativeBudgetPrepared>(ledger: fixture.ledger)
        #expect(staged.prepare(prepared))
        #expect(await staged.reviewAgain())
        #expect(staged.pending == nil && fixture.ledger.pendingReviews.isEmpty)
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test("Discard after the staged command saved keeps the record, and a later discard clears the draft")
    func discardAfterDispatch() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        let prepared = try await fixture.stage(limit: "20")
        #expect(await fixture.dispatch(prepared))
        #expect(!(await fixture.session.discard()))
        #expect(fixture.session.saved && fixture.session.failure == nil)
        #expect(await fixture.session.discard())
        #expect(try await fixture.store.read(spaceID: fixture.ledger.spaceID).isEmpty)
        #expect(fixture.ledger.book?.planning.budgets.map(\.budget.id) == [fixture.input.budgetID])
    }

    @Test("Discard is unresolved when the review cannot be abandoned, and storage when the draft stays")
    func discardBlockedOrUnstored() async throws {
        let blocked = try await DraftBehaviorFixture.make()
        let prepared = try await blocked.stage(limit: "20")
        try await blocked.repository.rotateAccess()
        #expect(!(await blocked.session.discard()))
        #expect(blocked.session.failure == .unresolved)
        #expect(try await blocked.lookupReview(prepared) != nil)
        #expect(try await blocked.store.read(spaceID: blocked.ledger.spaceID).count == 1)

        let unstored = try await DraftBehaviorFixture.make()
        #expect(await unstored.session.start(content: unstored.content, locale: englishLocale))
        await unstored.store.setFailure(discard: true)
        #expect(!(await unstored.session.discard()))
        #expect(unstored.session.failure == .storage && unstored.session.draft != nil)
    }

    @Test("A dispatched draft resumes as saved and finishes by removing the raw draft")
    func resumeAndFinishAccepted() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        await fixture.session.finishAccepted()
        #expect(fixture.session.failure == .unresolved)
        let prepared = try await fixture.stage(limit: "20")
        await fixture.session.finishAccepted()
        #expect(fixture.session.failure == .unresolved && !fixture.session.saved)
        #expect(await fixture.dispatch(prepared))
        let raw = try #require(try await fixture.store.read(spaceID: fixture.ledger.spaceID).first)
        let reopened = NativePlanningDraftSession(ledger: fixture.ledger)
        await reopened.loadDrafts()
        #expect(reopened.retained == [raw])
        await reopened.resume(raw)
        #expect(reopened.saved && reopened.failure == nil)
        await reopened.finishAccepted()
        #expect(reopened.draft == nil && reopened.failure == nil && reopened.retained.isEmpty)
        #expect(try await fixture.store.read(spaceID: fixture.ledger.spaceID).isEmpty)
    }

    @Test("Finish after acceptance reports storage when the raw draft cannot be removed")
    func finishAcceptedStorageFailure() async throws {
        let fixture = try await DraftBehaviorFixture.make()
        let prepared = try await fixture.stage(limit: "20")
        #expect(await fixture.dispatch(prepared))
        await fixture.store.setFailure(discard: true)
        await fixture.session.finishAccepted()
        #expect(fixture.session.saved && fixture.session.failure == .storage)
        #expect(fixture.session.draft != nil)
    }
}

@MainActor
private struct DraftBehaviorFixture {
    let session: NativePlanningDraftSession
    let ledger: NativeLedgerSession
    let repository: DraftBehaviorRepository
    let store: DraftBehaviorStore
    let reviews: NativeTestReviewStore
    let input: NativeBudgetInput
    let instant = Date(timeIntervalSince1970: 1_000)
    var content: NativePlanningDraftContent { .budget(input, limitText: "20", capText: "") }
    func source() throws -> CalculationReadBasis { try #require(ledger.financialRead).basis }

    static func make(load: Bool = true) async throws -> Self {
        let space = SpaceID(), repository = try DraftBehaviorRepository(space: space)
        let store = DraftBehaviorStore(), reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init()), reviewStore: reviews,
            planningDraftStore: store,
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        if load { await ledger.load() }
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        var input = NativeBudgetInput(spaceID: space, anchor: day, horizonEnd: day)
        input.name = "Budget"; input.currency = .eur
        return .init(
            session: .init(ledger: ledger), ledger: ledger, repository: repository, store: store, reviews: reviews,
            input: input)
    }

    func prepare(limit: String, at time: Date? = nil) throws -> NativeBudgetPrepared {
        try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money(limit, currency: .eur)), read: try #require(ledger.financialRead),
            deviceID: ledger.deviceID, at: time ?? instant)
    }

    func stage(limit: String) async throws -> NativeBudgetPrepared {
        #expect(await session.start(content: content, locale: englishLocale))
        let prepared = try prepare(limit: limit)
        #expect(await session.stage(prepared.command, expectedBasis: try source(), at: instant))
        return prepared
    }

    func dispatch(_ prepared: NativeBudgetPrepared) async -> Bool {
        await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
    }

    func lookupReview(_ prepared: NativeBudgetPrepared) async throws -> NativeReviewedLedgerCommand? {
        try await reviews.lookup(operationID: prepared.command.identity.operationID, spaceID: ledger.spaceID)
    }

    func commitOtherBudget() async throws {
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        var other = NativeBudgetInput(spaceID: ledger.spaceID, anchor: day, horizonEnd: day)
        other.name = "Other"; other.currency = .eur
        let prepared = try NativeBudgetPreparation.prepare(
            other, amounts: .init(limit: Money("5", currency: .eur)), read: try #require(ledger.financialRead),
            deviceID: ledger.deviceID, at: instant)
        #expect(await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant))
    }
}

private actor DraftBehaviorStore: NativePlanningDraftStore {
    private var values: [UUID: NativePlanningDraft] = [:]
    private var failRead = false
    private var failSave = false
    private var failDiscard = false
    private var holdNext = false
    private var held: CheckedContinuation<Void, Never>?
    private(set) var heldSaves = 0
    func setFailure(read: Bool = false, save: Bool = false, discard: Bool = false) {
        failRead = read; failSave = save; failDiscard = discard
    }
    func holdNextSave() { holdNext = true }
    func releaseSave() {
        held?.resume()
        held = nil
    }
    func read(spaceID: SpaceID) throws -> [NativePlanningDraft] {
        if failRead { throw DomainValidationError.invalidState("controlled raw read failure") }
        return values.values.filter { $0.spaceID == spaceID }
    }
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
        if holdNext {
            holdNext = false
            heldSaves += 1
            await withCheckedContinuation { held = $0 }
        }
        if failSave { throw DomainValidationError.invalidState("controlled raw save failure") }
        if let prior = values[draft.id] {
            guard prior.revision == expectedRevision else { throw DomainValidationError.conflict }
            try draft.requireContinuation(of: prior)
        } else {
            guard expectedRevision == .initial else { throw DomainValidationError.conflict }
        }
        let accepted = try NativePlanningDraft(
            id: draft.id, sourceBasis: draft.sourceBasis, units: draft.units, content: draft.content,
            inputLocaleIdentifier: draft.inputLocaleIdentifier, revision: expectedRevision.advanced(),
            preparedReference: draft.preparedReference)
        values[draft.id] = accepted
        return accepted
    }
    func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) throws {
        if failDiscard { throw DomainValidationError.invalidState("controlled raw discard failure") }
        guard values[draft.id] == draft, draft.revision == expectedRevision else {
            throw DomainValidationError.conflict
        }
        values.removeValue(forKey: draft.id)
    }
}

private actor DraftBehaviorRepository: LedgerRepository {
    private var book: LedgerBook
    private let storeID = UUID(), owner = EntityID<LocalIdentity>()
    private var access = Revision.initial
    private var failRead = false
    private var commits = 0
    init(space: SpaceID) throws { book = try LedgerBook(spaceID: space) }
    func dispatchCount() -> Int { commits }
    func setFailRead(_ value: Bool) { failRead = value }
    func rotateAccess() throws { access = try access.advanced() }
    func read(spaceID: SpaceID) throws -> FinancialEngineRead {
        if failRead { throw DomainValidationError.invalidState("controlled ledger read failure") }
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: spaceID, principal: owner, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: spaceID, generation: access)))
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        commits += 1
        guard expectedBasis == (try read(spaceID: book.spaceID)).basis else { throw DomainValidationError.conflict }
        let result = try book.applying(command, at: instant)
        book = result.book
        return try .init(application: result, read: read(spaceID: book.spaceID))
    }
}
