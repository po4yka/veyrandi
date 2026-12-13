import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeAnalysisSessionTests {
    @Test func explicitReviewProducesSavedSessionHistoryWithoutImplicitDispatch() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory(),
                now: Date.init), now: Date.init)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(session.readiness != nil)
        #expect(await model.calls == 0)
        #expect(await session.review(fixture.request, disclosure: .init(read: fixture.read, hidden: false)))
        guard let prepared = session.prepared else {
            Issue.record("Explicit review did not capture Core facts"); return
        }
        #expect(prepared.facts.first?.balance == .anchored(try Money("100.25", currency: .eur)))
        #expect(await model.calls == 0)
        #expect(await session.performReviewed(disclosure: .init(read: fixture.read, hidden: false)))
        guard case .saved(let record, .current) = session.delivery else {
            Issue.record("Saved session delivery absent"); return
        }
        #expect(record.state == .validated)
        #expect(session.history == [record])
        #expect(await model.calls == 1)
    }
}

@MainActor
struct NativeAnalysisNextRequestTests {
    @Test func explicitNewRequestClearsTransientResultAndKeepsOriginalHistory() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory(),
                now: Date.init), now: Date.init)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: .init(read: fixture.read, hidden: false)))
        #expect(await session.performReviewed(disclosure: .init(read: fixture.read, hidden: false)))
        let original = session.history
        #expect(original.count == 1)
        #expect(session.beginNewRequest())
        #expect(session.prepared == nil)
        #expect(session.delivery == nil)
        #expect(session.failure == nil)
        #expect(session.history == original)
        #expect(await model.calls == 1)
    }

    @Test func generatingRequestCannotBeReplacedOrCleared() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel(pause: true)
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory(),
                now: Date.init), now: Date.init)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: .init(read: fixture.read, hidden: false)))
        let prepared = session.prepared
        let run = Task { await session.performReviewed(disclosure: .init(read: fixture.read, hidden: false)) }
        while await model.calls == 0 { await Task.yield() }
        #expect(session.isRunning)
        #expect(!session.beginNewRequest())
        #expect(session.prepared == prepared)
        await model.release()
        #expect(await run.value)
        #expect(await model.calls == 1)
    }

    @Test func loadingCurrentHistoryCannotClearThePreviousDelivery() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory(),
                now: Date.init), now: Date.init)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: .init(read: fixture.read, hidden: false)))
        #expect(await session.performReviewed(disclosure: .init(read: fixture.read, hidden: false)))
        let delivery = session.delivery, prepared = session.prepared, history = session.history
        let readinessCalls = await model.readinessCalls
        await model.pauseNextReadiness()
        let load = Task { await session.load(spaceID: fixture.read.basis.spaceID, language: .english) }
        while await model.readinessCalls == readinessCalls { await Task.yield() }
        #expect(session.isLoading)
        #expect(!session.beginNewRequest())
        #expect(session.delivery == delivery)
        #expect(session.prepared == prepared)
        #expect(session.history == history)
        await model.release()
        #expect(await load.value)
        #expect(await model.calls == 1)
    }

    @Test func unfinishedHistoryCannotBeDiscardedByNewRequest() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model,
                history: AnalysisSessionHistory(rejectValidated: true), now: Date.init), now: Date.init)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: .init(read: fixture.read, hidden: false)))
        #expect(await session.performReviewed(disclosure: .init(read: fixture.read, hidden: false)))
        guard case .historyUnsaved = session.delivery else { Issue.record("Missing actual final-save failure"); return }
        let prepared = session.prepared
        #expect(!session.beginNewRequest())
        #expect(session.prepared == prepared)
        guard case .historyUnsaved = session.delivery else {
            Issue.record("Original unsaved result was cleared"); return
        }
        #expect(await model.calls == 1)
    }
}

struct NativeAnalysisSessionFixture {
    let read: FinancialEngineRead
    let request: NativeAccountAnalysisRequest

    init(currencies: [Currency] = [.eur], selectedIndex: Int = 0) throws {
        let space = SpaceID(), owner = try LocalIdentity(displayName: "Synthetic owner")
        let now = Date(), cutoff = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: now)
        var book = try LedgerBook(spaceID: space)
        var unitIDs: [EntityID<AccountUnit>] = []
        for (index, currency) in currencies.enumerated() {
            let setup = NativeAccountSetup()
            let command = try setup.command(
                .init(
                    name: "Synthetic account \(index + 1)", type: .bank,
                    opening: Money("100.25", currency: currency), date: cutoff),
                spaceID: space, deviceID: UUID(), instant: now)
            book = try book.applying(command, at: now).book
            unitIDs.append(setup.unitID)
        }
        let basis = try CalculationReadBasis(
            spaceID: space, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
            accessRevision: .init(spaceID: space, generation: .initial))
        read = try .init(ledger: book, basis: basis)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: space)
        let consent = ConsentScope(
            owner: owner.id,
            terms: try .init(
                scope: scope, recipients: [], funding: .application,
                validity: GrantValidity(issuedAt: now.addingTimeInterval(-60), expiresAt: now.addingTimeInterval(3600)))
        )
        let provider = try ProviderProfile(serviceID: "apple.on-device", label: "On device", route: .local)
        let profile = try AIProfile(
            provider: provider.id, modelID: NativeAnalysisModelInfo.onDeviceModelID, funding: .application)
        let conversation = AIConversation(metadata: metadata, profile: profile.id, consent: consent.id)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
            request: .init(scope: scope, recipients: [], funding: .application))
        request = .init(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: [unitIDs[selectedIndex]], cutoff: cutoff, conversation: .init(question: "How much?"))
    }

    func prepared() async throws -> NativeAnalysisPrepared {
        let service = NativeAnalysisService(
            repository: AnalysisSessionRepository(read), model: AnalysisSessionModel(),
            history: AnalysisSessionHistory(),
            now: Date.init)
        return try await service.prepare(request)
    }

    func anotherRun() throws -> NativeAccountAnalysisRequest {
        let parts = request.authorization, space = read.basis.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date())
        let conversation = AIConversation(metadata: metadata, profile: parts.profile.id, consent: parts.consent.id)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
            request: .init(scope: parts.consent.terms.scope, recipients: [], funding: .application))
        return .init(
            run: run,
            authorization: .init(
                consent: parts.consent, conversation: conversation, profile: parts.profile, provider: parts.provider),
            selectedUnits: request.selectedUnits, cutoff: request.cutoff, conversation: request.conversation)
    }
}

private actor AnalysisSessionRepository: LedgerRepository {
    var value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func publish(_ read: FinancialEngineRead) { value = read }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("Controlled read-only native analysis source")
    }
}
private actor AnalysisSessionModel: NativeAnalysisModel {
    private(set) var calls = 0
    let pause: Bool
    private var pauseReadiness = false
    private(set) var readinessCalls = 0
    func pauseNextReadiness() { pauseReadiness = true }
    private var continuation: CheckedContinuation<Void, Never>?
    init(pause: Bool = false) { self.pause = pause }
    func release() { continuation?.resume(); continuation = nil }
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        readinessCalls += 1
        if pauseReadiness {
            pauseReadiness = false
            await withCheckedContinuation { continuation = $0 }
        }
        return .available(.init(contextSize: 4096, runtime: "Controlled session model"))
    }
    func converse(_ input: NativeConversationInput) async -> NativeAnalysisSelection {
        calls += 1
        if pause { await withCheckedContinuation { continuation = $0 } }
        return .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
    }
}
private actor AnalysisSessionHistory: NativeAnalysisHistoryStore {
    let rejectValidated: Bool
    init(rejectValidated: Bool = false) { self.rejectValidated = rejectValidated }
    var records: [NativeAnalysisRecord] = []
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] {
        records
    }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord {
        if rejectValidated && record.state == .validated { throw DomainValidationError.conflict }
        if let index = records.firstIndex(where: { $0.prepared.request.run.id == record.prepared.request.run.id }) {
            guard records[index].revision == expectedRevision else { throw DomainValidationError.conflict }
            let accepted = NativeAnalysisRecord(
                prepared: record.prepared, state: record.state, selection: record.selection,
                failure: record.failure, withheldUsage: record.withheldUsage,
                revision: try records[index].revision.advanced())
            records[index] = accepted; return accepted
        }
        records.append(record); return record
    }
}

@MainActor
struct NativeAnalysisAmbiguousAccountTests {
    @Test func hiddenSameCurrencyContextRequiresExplicitRevealWithoutClearingOriginalReview() async throws {
        let fixture = try NativeAnalysisSessionFixture(currencies: [.eur, .eur], selectedIndex: 1)
        let model = AnalysisSessionModel(), history = AnalysisSessionHistory()
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model, history: history, now: Date.init),
            now: Date.init)
        let shell = ShellState(space: .personal(locale: .init(identifier: "en_US")), now: Date())
        shell.setAmountsHidden(true)
        let hidden = NativeAnalysisAccountDisclosure(read: fixture.read, hidden: shell.amountsHidden)
        #expect(fixture.read.ledger.journal.count == 2)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(hidden.requiresReveal(fixture.request.selectedUnits))
        #expect(!(await session.review(fixture.request, disclosure: hidden)))
        #expect(session.prepared == nil)
        #expect(await model.calls == 0)
        shell.setAmountsHidden(false)
        let visible = NativeAnalysisAccountDisclosure(read: fixture.read, hidden: shell.amountsHidden)
        #expect(await session.review(fixture.request, disclosure: visible))
        let original = try #require(session.prepared)
        #expect(original.facts.map(\.unit.id) == Array(fixture.request.selectedUnits))
        shell.setAmountsHidden(true)
        #expect(!(await session.performReviewed(disclosure: .init(read: fixture.read, hidden: shell.amountsHidden))))
        #expect(session.prepared == original)
        #expect(session.history.isEmpty)
        #expect(await model.calls == 0)
        shell.setAmountsHidden(false)
        #expect(await session.performReviewed(disclosure: .init(read: fixture.read, hidden: shell.amountsHidden)))
        let saved = session.history
        #expect(saved.count == 1)
        #expect(saved.first?.prepared == original)
        #expect(await model.calls == 1)
        #expect(session.beginNewRequest())
        #expect(!(await session.review(fixture.request, disclosure: hidden)))
        #expect(session.history == saved)
        #expect(await model.calls == 1)
    }

    @Test(arguments: [[Currency.eur], [.eur, .usd]])
    func hiddenUnambiguousContextsRemainUsable(currencies: [Currency]) async throws {
        let fixture = try NativeAnalysisSessionFixture(currencies: currencies)
        let model = AnalysisSessionModel()
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory(),
                now: Date.init), now: Date.init)
        let hidden = NativeAnalysisAccountDisclosure(read: fixture.read, hidden: true)
        #expect(!hidden.requiresReveal(fixture.request.selectedUnits))
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: hidden))
        #expect(await session.performReviewed(disclosure: hidden))
        #expect(session.history.first?.prepared.facts.map(\.unit.id) == Array(fixture.request.selectedUnits))
        #expect(await model.calls == 1)
    }
}

@MainActor
struct NativeAnalysisStaleDisclosureTests {
    @Test func changedAcceptedGenerationReportsStaleReviewAndKeepsOriginalRequestAndHistory() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let repository = AnalysisSessionRepository(fixture.read)
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: repository, model: model, history: AnalysisSessionHistory(), now: Date.init), now: Date.init
        )
        let originalDisclosure = NativeAnalysisAccountDisclosure(read: fixture.read, hidden: false)
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: originalDisclosure))
        #expect(await session.performReviewed(disclosure: originalDisclosure))
        let history = session.history
        #expect(history.count == 1)
        #expect(session.beginNewRequest())
        let request = try fixture.anotherRequest()
        #expect(request.run.id != fixture.request.run.id)
        #expect(await session.review(request, disclosure: originalDisclosure))
        let original = try #require(session.prepared)
        let changed = try fixture.advancedRead()
        #expect(changed.ledger.journal.count == fixture.read.ledger.journal.count + 1)
        #expect(changed.basis.storeGeneration > original.source.storeGeneration)
        await repository.publish(changed)
        #expect(!(await session.performReviewed(disclosure: .init(read: changed, hidden: false))))
        #expect(session.failure == .request(.staleReview))
        #expect(session.prepared == original && session.prepared?.request == request)
        #expect(session.history == history && session.delivery == nil && !session.isRunning)
        #expect(await model.calls == 1)
    }

    @Test func changedSourceAtPreparationReportsStaleReviewWithoutPublishingMismatchedFacts() async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let repository = AnalysisSessionRepository(fixture.read)
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: repository, model: model, history: AnalysisSessionHistory(), now: Date.init), now: Date.init
        )
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        let captured = NativeAnalysisAccountDisclosure(read: fixture.read, hidden: false)
        let changed = try fixture.advancedRead()
        await repository.publish(changed)
        #expect(!(await session.review(fixture.request, disclosure: captured)))
        #expect(session.failure == .request(.staleReview))
        #expect(session.prepared == nil && session.delivery == nil && !session.isLoading)
        #expect(session.history.isEmpty)
        #expect(await model.calls == 0)
    }

    @Test(arguments: ["store", "principal", "access"])
    func changedAuthorityReportsAccessChangedWithoutDispatchOrReviewReplacement(kind: String) async throws {
        let fixture = try NativeAnalysisSessionFixture(), model = AnalysisSessionModel()
        let repository = AnalysisSessionRepository(fixture.read)
        let session = NativeAnalysisSession(
            service: NativeAnalysisService(
                repository: repository, model: model, history: AnalysisSessionHistory(), now: Date.init), now: Date.init
        )
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request, disclosure: .init(read: fixture.read, hidden: false)))
        let original = try #require(session.prepared), history = session.history
        let old = fixture.read.basis
        let principal: EntityID<LocalIdentity> = kind == "principal" ? .init() : old.principal
        let basis = try CalculationReadBasis(
            spaceID: old.spaceID, principal: principal, storeID: kind == "store" ? UUID() : old.storeID,
            storeGeneration: old.storeGeneration,
            accessRevision: kind == "access"
                ? .init(spaceID: old.spaceID, generation: old.accessRevision.generation.advanced()) : old.accessRevision
        )
        let changed = try FinancialEngineRead(ledger: fixture.read.ledger, basis: basis)
        await repository.publish(changed)
        #expect(!(await session.performReviewed(disclosure: .init(read: changed, hidden: false))))
        #expect(session.failure == .request(.accessChanged))
        #expect(session.prepared == original && session.history == history && session.delivery == nil)
        #expect(await model.calls == 0)
    }
}

private extension NativeAnalysisSessionFixture {
    func advancedRead() throws -> FinancialEngineRead {
        let now = request.run.metadata.createdAt
        let command = try NativeAccountSetup().command(
            .init(
                name: "Accepted later account", type: .bank, opening: Money("25", currency: .usd),
                date: request.cutoff),
            spaceID: read.basis.spaceID, deviceID: UUID(), instant: now)
        let accepted = try read.ledger.applying(command, at: now).book
        return try .init(
            ledger: accepted,
            basis: .init(
                spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: read.basis.storeID,
                storeGeneration: accepted.generation, accessRevision: read.basis.accessRevision))
    }

    func anotherRequest() throws -> NativeAccountAnalysisRequest {
        try .init(
            run: .init(
                metadata: request.run.metadata, conversation: request.run.conversation, request: request.run.request),
            authorization: request.authorization, selectedUnits: request.selectedUnits,
            cutoff: request.cutoff, language: request.language, conversation: request.conversation)
    }
}
