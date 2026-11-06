import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAnalysisHistoryTests {
    @Test func realHistoryReopenRetainsOriginalFactsAndInterruptedAttempt() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: HistoryReadinessModel(), history: history)
        let prepared = try await service.prepare(fixture.request)
        let original = NativeAnalysisRecord(prepared: prepared, state: .generating)
        _ = try await history.save(original, expectedRevision: nil)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows.count == 1)
        #expect(rows.first?.prepared == prepared)
        #expect(rows.first?.state == .unknown)
        #expect(try rows.first?.prepared.validatedContext() == prepared.validatedContext())
    }

    @Test func historyRejectsChangedOriginalBasisAndPreservesAcceptedTerminalReceipt() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let history = try SwiftDataAnalysisHistoryStore(
            storeURL: fixture.directory.appending(path: "analysis.sqlite"),
            spaceID: fixture.request.run.metadata.spaceID)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: HistoryReadinessModel(), history: history)
        let prepared = try await service.prepare(fixture.request)
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let selection = NativeAnalysisSelection(blocks: [.init(section: .balances, factIDs: prepared.facts.map(\.id))])
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        #expect(completed.revision == Revision(1))
        #expect(try await history.save(completed, expectedRevision: .initial) == completed)
        await #expect(throws: DomainValidationError.conflict) {
            try await history.save(
                .init(prepared: prepared, state: .cancelled, failure: .cancelled), expectedRevision: Revision(1))
        }
        let rows = try await history.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        #expect(
            try await history.records(
                spaceID: prepared.source.spaceID, principal: .init(), storeID: prepared.source.storeID
            ).isEmpty)
    }

    @Test func interruptedOriginalRunIsUnknownAndNeverAutomaticallyRedispatched() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID),
            model = HistoryReadinessModel()
        let first = NativeAnalysisService(repository: fixture.repository, model: model, history: history)
        let prepared = try await first.prepare(fixture.request)
        _ = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID)
        let resumed = NativeAnalysisService(repository: fixture.repository, model: model, history: reopened)
        #expect(try await resumed.perform(prepared) == .withheld(prepared.request.run.id, .unknownOutcome))
        #expect(await model.calls == 0)
        #expect(try await resumed.records(spaceID: prepared.source.spaceID).first?.state == .unknown)
    }

    @Test func deniedHistorySaveDoesNotReplaceOriginalPendingAttempt() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: HistoryReadinessModel(), history: history)
        let prepared = try await service.prepare(fixture.request)
        _ = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let denied = try SwiftDataAnalysisHistoryStore(
            storeURL: url, spaceID: fixture.request.run.metadata.spaceID, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await denied.save(
                .init(prepared: prepared, state: .cancelled, failure: .cancelled), expectedRevision: .initial)
        }
        let rows = try await history.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows.first?.state == .unknown)
        #expect(rows.first?.revision == .initial)
    }
}

struct NativeAnalysisSpendingHistoryTests {
    @Test func conversationTurnKeepsItsQuestionAnswerAndRecheckAfterRestart() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make(question: .spending, conversation: "How much is left?")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let spaceID = fixture.request.run.metadata.spaceID
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: spaceID)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: HistoryReadinessModel(), history: history)
        let prepared = try await service.prepare(fixture.request)
        let value = try #require(prepared.conversationValues.first)
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let reply = NativeConversationReply(sentences: [.init(text: "You have {\(value.id)}.", evidence: [value.id])])
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: .init(blocks: [], reply: reply)),
            expectedRevision: started.revision)

        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: spaceID)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        let row = try #require(rows.first)
        #expect(row.prepared.request.conversation?.question == "How much is left?")
        #expect(row.answer?.sentences.first?.parts.contains(.amount(value.money)) == true)
    }

    @Test func spendingFactsAndTheirSelectionSurviveAReopen() async throws {
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(
                source: "Manual", date: FinancialDate(year: 2026, month: 9, day: 20), observedAt: Date(),
                manualOverride: true))
        let options = NativeSpendingRequest(
            period: .since(try FinancialDate(year: 2026, month: 9, day: 6)), currency: .eur, rates: [rate])
        let fixture = try await NativeAnalysisDiskFixture.make(question: .spending, spending: options)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let space = fixture.request.run.metadata.spaceID
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: HistoryReadinessModel(), history: history)
        let base = try await service.prepare(fixture.request)
        let window = try #require(base.spending?.window)
        let groceries = NativeSpendingCategoryFact(
            category: .init(spaceID: space, id: .init()), name: "Groceries",
            current: try Money("70.00", currency: .eur),
            previous: try Money("40.00", currency: .eur), events: [.init(spaceID: space, id: .init())])
        let prepared = NativeAnalysisPrepared(
            request: base.request, source: base.source, facts: base.facts, capturedAt: base.capturedAt,
            manifestID: base.manifestID, model: base.model,
            spending: .init(window: window, currency: .eur, categories: [groceries], complete: false))
        let selection = NativeAnalysisSelection(blocks: [.init(section: .drivers, factIDs: [groceries.id])])
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        #expect(rows.first?.prepared.spending == prepared.spending)
        #expect(rows.first?.prepared.request.spending == options)
    }
}

struct NativeAnalysisDiskFixture {
    let directory: URL
    let repository: SwiftDataLedgerRepository
    let request: NativeAccountAnalysisRequest

    static func make(
        question: NativeAnalysisQuestion = .overview, spending: NativeSpendingRequest? = nil,
        conversation asked: String? = nil
    ) async throws -> Self {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let space = SpaceID(), owner = try LocalIdentity(displayName: "Synthetic analysis owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: directory.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        let now = Date(), day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: now)
        let account = try Account(metadata: metadata, name: "Synthetic analysis account", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100.25", currency: .eur), date: day)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "analysis-synthetic-setup"),
            operations: [.account(account), .unit(unit), .opening(opening)], authorDeviceID: UUID())
        let initialBasis = try await repository.read(spaceID: space).basis
        _ = try await repository.commit(command, expectedBasis: initialBasis, at: now)
        let scope = try question.scope(spaceID: space, cutoff: day)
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
        let request = NativeAccountAnalysisRequest(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: [unit.id], cutoff: day, question: question, spending: spending,
            conversation: asked.map { .init(question: $0) })
        return .init(directory: directory, repository: repository, request: request)
    }
}

private actor HistoryReadinessModel: NativeAnalysisModel {
    private(set) var calls = 0
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled readiness boundary"))
    }
    func generate(_ input: NativeAnalysisModelInput) throws -> NativeAnalysisSelection {
        calls += 1
        throw NativeAnalysisFailure.generationFailed
    }
}
