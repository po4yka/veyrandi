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
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory()))
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(session.readiness != nil)
        #expect(await model.calls == 0)
        #expect(await session.review(fixture.request))
        guard let prepared = session.prepared else {
            Issue.record("Explicit review did not capture Core facts"); return
        }
        #expect(prepared.facts.first?.balance == .anchored(try Money("100.25", currency: .eur)))
        #expect(await model.calls == 0)
        #expect(await session.performReviewed())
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
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory()))
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request))
        #expect(await session.performReviewed())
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
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory()))
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request))
        let prepared = session.prepared
        let run = Task { await session.performReviewed() }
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
                repository: AnalysisSessionRepository(fixture.read), model: model, history: AnalysisSessionHistory()))
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request))
        #expect(await session.performReviewed())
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
                history: AnalysisSessionHistory(rejectValidated: true)))
        #expect(await session.load(spaceID: fixture.read.basis.spaceID, language: .english))
        #expect(await session.review(fixture.request))
        #expect(await session.performReviewed())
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

    init() throws {
        let space = SpaceID(), owner = try LocalIdentity(displayName: "Synthetic owner")
        let now = Date(), cutoff = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: now)
        let account = try Account(metadata: metadata, name: "Synthetic account", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100.25", currency: .eur), date: cutoff)
        let book = try LedgerBook(spaceID: space, accounts: [account], units: [unit], openings: [opening])
        let basis = try CalculationReadBasis(
            spaceID: space, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
            accessRevision: .init(spaceID: space, generation: .initial))
        read = try .init(ledger: book, basis: basis)
        let scope = try AnalysisScope(spaces: [space], domains: [.accounts])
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
            selectedUnits: [unit.id], cutoff: cutoff)
    }
}

private actor AnalysisSessionRepository: LedgerRepository {
    let value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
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
    func generate(_ input: NativeAnalysisModelInput) async -> NativeAnalysisSelection {
        calls += 1
        if pause { await withCheckedContinuation { continuation = $0 } }
        return .init(blocks: [.init(section: .balances, factIDs: input.facts.map(\.id))])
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
                failure: record.failure, revision: try records[index].revision.advanced())
            records[index] = accepted; return accepted
        }
        records.append(record); return record
    }
}
