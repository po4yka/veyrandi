import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativePlanningDraftSessionTests {
    @Test func incompleteRawFieldsPublishImmediatelyPauseAndResumeWithoutFinancialDispatch() async throws {
        let fixture = try await PlanningSessionFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: Locale(identifier: "ru_RU")))
        var input = fixture.input
        input.name = "Paused budget"; input.currency = nil
        fixture.session.updateInput(.budget(input, limitText: "12,", capText: ""))
        let visible = try #require(fixture.session.draft)
        #expect(visible.content == .budget(input, limitText: "12,", capText: ""))
        #expect(await fixture.session.pause())
        #expect(fixture.session.draft == nil)
        let retained = try #require(await fixture.drafts.read(spaceID: fixture.ledger.spaceID).first)
        #expect(retained.content == .budget(input, limitText: "12,", capText: ""))
        #expect(retained.inputLocaleIdentifier == "ru_RU")
        let reopened = NativePlanningDraftSession(ledger: fixture.ledger)
        await reopened.resume(retained)
        #expect(reopened.draft == retained)
        #expect(await fixture.repository.dispatchCount() == 0)
        #expect(fixture.ledger.book?.planning.budgets.isEmpty == true)
    }

    @Test func openingReadFillsTheLedgerSessionWithoutASecondRead() async throws {
        let fixture = try await PlanningSessionFixture.make()
        let opened = try #require(fixture.ledger.financialRead)
        let unreadable = try PlanningSessionRepository(space: SpaceID())
        let session = NativeLedgerSession(
            repository: unreadable, draftStore: PlanningUnusedEntryStore(),
            entryDefaultsStore: PlanningUnusedDefaults(), reviewStore: fixture.reviews,
            planningDraftStore: fixture.drafts,
            executor: NativeTestReviewedExecutor(repository: unreadable, reviews: fixture.reviews),
            spaceID: fixture.ledger.spaceID, deviceID: UUID(), now: Date.init)
        await session.load()
        #expect(session.failure == .open)
        #expect(session.book == nil)
        await session.load(opened)
        #expect(session.failure == nil)
        #expect(session.financialRead?.basis == opened.basis)
    }

    @Test func stageRetainsExactCommonReviewAndRawPointerWithoutDispatch() async throws {
        let fixture = try await PlanningSessionFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: Locale(identifier: "en_US")))
        let source = try #require(fixture.ledger.financialRead)
        let prepared = try NativeBudgetPreparation.prepare(
            fixture.input, amounts: .init(limit: Money("20", currency: .eur)), read: source,
            deviceID: fixture.ledger.deviceID, at: fixture.instant)
        #expect(await fixture.session.stage(prepared.command, expectedBasis: source.basis, at: fixture.instant))
        let retained = try #require(
            await fixture.reviews.lookup(
                operationID: prepared.command.identity.operationID, spaceID: fixture.ledger.spaceID))
        #expect(retained.command == prepared.command)
        #expect(retained.basis == source.basis)
        let raw = try #require(await fixture.drafts.read(spaceID: fixture.ledger.spaceID).first)
        #expect(raw.preparedReference?.operationID == retained.operationID)
        #expect(raw.preparedReference?.payloadDigest == retained.command.identity.payloadDigest)
        #expect(await fixture.repository.dispatchCount() == 0)
        let resumed = NativePlanningDraftSession(ledger: fixture.ledger)
        await resumed.resume(raw)
        #expect(resumed.review == retained)
    }

    @Test func unresolvedPreparedPointerCannotRetainAChangedPayloadAfterListRefresh() async throws {
        let fixture = try await PlanningSessionFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: Locale(identifier: "en_US")))
        let source = try #require(fixture.ledger.financialRead)
        let original = try NativeBudgetPreparation.prepare(
            fixture.input, amounts: .init(limit: Money("20", currency: .eur)), read: source,
            deviceID: fixture.ledger.deviceID, at: fixture.instant)
        #expect(await fixture.session.stage(original.command, expectedBasis: source.basis, at: fixture.instant))
        let retained = try #require(fixture.session.review)
        let raw = try #require(fixture.session.draft)
        try await fixture.reviews.discardForUITest(retained, current: source)
        let reopened = NativePlanningDraftSession(ledger: fixture.ledger)
        await reopened.resume(raw)
        #expect(reopened.failure == .unresolved)
        await reopened.loadDrafts()
        let changed = try NativeBudgetPreparation.prepare(
            fixture.input, amounts: .init(limit: Money("21", currency: .eur)), read: source,
            deviceID: fixture.ledger.deviceID, at: fixture.instant.addingTimeInterval(1))
        #expect(
            !(await reopened.stage(
                changed.command, expectedBasis: source.basis, at: fixture.instant.addingTimeInterval(1))))
        let rebound = try await fixture.reviews.lookup(
            operationID: original.command.identity.operationID, spaceID: fixture.ledger.spaceID)
        #expect(rebound == nil)
        #expect(reopened.failure == .unresolved)
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test func closedDraftCannotBindAnotherValidOwnerUnderItsOperationIdentity() async throws {
        let fixture = try await PlanningSessionFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: Locale(identifier: "en_US")))
        let source = try #require(fixture.ledger.financialRead)
        var other = NativeBudgetInput(
            spaceID: fixture.ledger.spaceID, anchor: fixture.input.anchor, horizonEnd: fixture.input.horizonEnd)
        other.name = "Other owner"; other.currency = .eur
        let prepared = try NativeBudgetPreparation.prepare(
            other, amounts: .init(limit: Money("20", currency: .eur)), read: source,
            deviceID: fixture.ledger.deviceID, at: fixture.instant)
        let wrongOwner = try LedgerCommand(
            identity: .init(
                operationID: fixture.input.operationID, payloadDigest: prepared.command.identity.payloadDigest),
            operations: prepared.command.operations, authorDeviceID: fixture.ledger.deviceID, detailedHistory: true)
        #expect(!(await fixture.session.stage(wrongOwner, expectedBasis: source.basis, at: fixture.instant)))
        let retained = try await fixture.reviews.lookup(
            operationID: fixture.input.operationID, spaceID: fixture.ledger.spaceID)
        #expect(retained == nil)
        #expect(fixture.session.failure == .changedSource)
        #expect(await fixture.repository.dispatchCount() == 0)
    }

    @Test func pointerWriteFailureKeepsRawInputsAndNeverDispatchesRetainedCommand() async throws {
        let fixture = try await PlanningSessionFixture.make()
        #expect(await fixture.session.start(content: fixture.content, locale: Locale(identifier: "en_US")))
        let before = try #require(await fixture.drafts.read(spaceID: fixture.ledger.spaceID).first)
        let source = try #require(fixture.ledger.financialRead)
        let prepared = try NativeBudgetPreparation.prepare(
            fixture.input, amounts: .init(limit: Money("20", currency: .eur)), read: source,
            deviceID: fixture.ledger.deviceID, at: fixture.instant)
        await fixture.drafts.setFailure(true)
        #expect(!(await fixture.session.stage(prepared.command, expectedBasis: source.basis, at: fixture.instant)))
        #expect(fixture.session.failure == .storage)
        #expect(await fixture.drafts.read(spaceID: fixture.ledger.spaceID) == [before])
        #expect(await fixture.repository.dispatchCount() == 0)
        let retainedReview = try await fixture.reviews.lookup(
            operationID: prepared.command.identity.operationID, spaceID: fixture.ledger.spaceID)
        #expect(retainedReview != nil)
    }
}

private struct PlanningSessionFixture {
    let session: NativePlanningDraftSession
    let ledger: NativeLedgerSession
    let repository: PlanningSessionRepository
    let drafts: PlanningSessionStore
    let reviews: NativeTestReviewStore
    let input: NativeBudgetInput
    let instant = Date(timeIntervalSince1970: 1_000)
    var content: NativePlanningDraftContent { .budget(input, limitText: "20", capText: "") }

    @MainActor static func make() async throws -> Self {
        let space = SpaceID(), repository = try PlanningSessionRepository(space: space)
        let drafts = PlanningSessionStore(), reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: PlanningUnusedEntryStore(),
            entryDefaultsStore: PlanningUnusedDefaults(),
            reviewStore: reviews, planningDraftStore: drafts,
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        var input = NativeBudgetInput(spaceID: space, anchor: day, horizonEnd: day)
        input.name = "Budget"; input.currency = .eur
        return .init(
            session: .init(ledger: ledger), ledger: ledger, repository: repository,
            drafts: drafts, reviews: reviews, input: input)
    }
}

private actor PlanningSessionStore: NativePlanningDraftStore {
    private var values: [UUID: NativePlanningDraft] = [:]
    private var failing = false
    func setFailure(_ value: Bool) { failing = value }
    func read(spaceID: SpaceID) -> [NativePlanningDraft] { values.values.filter { $0.spaceID == spaceID } }
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) throws -> NativePlanningDraft {
        guard !failing else { throw DomainValidationError.invalidState("injected raw storage failure") }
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
        guard values[draft.id] == draft, draft.revision == expectedRevision else {
            throw DomainValidationError.conflict
        }
        values.removeValue(forKey: draft.id)
    }
}

private actor PlanningSessionRepository: LedgerRepository {
    private var book: LedgerBook
    private let storeID = UUID(), owner = EntityID<LocalIdentity>()
    private var attempts = 0
    init(space: SpaceID) throws { book = try LedgerBook(spaceID: space) }
    func dispatchCount() -> Int { attempts }
    func read(spaceID: SpaceID) throws -> FinancialEngineRead {
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: spaceID, principal: owner, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: spaceID, generation: .initial)))
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        attempts += 1
        guard expectedBasis == (try read(spaceID: book.spaceID)).basis else { throw DomainValidationError.conflict }
        let result = try book.applying(command, at: instant)
        book = result.book
        return try .init(application: result, read: read(spaceID: book.spaceID))
    }
}

private actor PlanningUnusedEntryStore: NativeEntryDraftStore {
    func read(spaceID: SpaceID) -> [NativeEntryDraft] { [] }
    func save(_ draft: NativeEntryDraft) throws { throw DomainValidationError.invalidState("unused entry fixture") }
    func remove(id: UUID, spaceID: SpaceID) throws { throw DomainValidationError.invalidState("unused entry fixture") }
}
private actor PlanningUnusedDefaults: NativeEntryDefaultsStore {
    func read() throws -> NativeEntryDefaults { try .init() }
    func save(_ value: NativeEntryDefaults, expectedRevision: Revision) throws -> NativeEntryDefaults {
        throw DomainValidationError.invalidState("unused defaults fixture")
    }
}
