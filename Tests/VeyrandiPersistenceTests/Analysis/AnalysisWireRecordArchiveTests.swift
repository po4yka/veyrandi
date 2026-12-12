import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

@Suite("Analysis history archive format")
struct AnalysisWireRecordArchiveTests {
    @Test func cardPeriodsRetainTheirBoundsAndImportChoice() throws {
        let today = try FinancialDate(year: 2026, month: 11, day: 18)
        let year = try NativeSubscriptionPlan.window(after: today)
        let weeks = NativeSpendingRequest.Period.weeks(
            ending: try today.adding(days: -3), includesImported: false, category: .init())
        let work = try NativeWorkAnalysis(
            cost: Money("15", currency: .eur), hours: ExactDecimal("1.25"), pay: .gross,
            converted: true, rounded: false)
        for period in [weeks, .work(try .init(start: today, end: today), work), .subscriptionYear(year)] {
            let request = NativeSpendingRequest(period: period, currency: .eur)
            let data = try JSONEncoder().encode(AnalysisWireSpendingRequest(request))
            let restored = try JSONDecoder().decode(AnalysisWireSpendingRequest.self, from: data).value()
            #expect(restored == request)
        }
    }

    @Test("A failed attempt keeps its failure code across a history reopen")
    func failureCodeSurvivesReopen() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let prepared = try await prepare(fixture, history: history)
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let failed = try await history.save(
            .init(prepared: prepared, state: .failed, failure: .generationFailed), expectedRevision: started.revision)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [failed])
        #expect(rows.first?.failure == .generationFailed)
        #expect(rows.first?.state == .failed)
    }

    @Test("Reported token use and charge stay with a validated answer across a history reopen")
    func reportedUsageSurvivesReopen() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let prepared = try await prepare(fixture, history: history)
        let usage = NativeAIUsage(inputTokens: 120, outputTokens: 40, reportedCostUSD: "0.0042")
        let selection = NativeAnalysisSelection(
            reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]), usage: usage)
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        let retained = try #require(rows.first?.selection?.usage)
        #expect(retained.inputTokens == 120)
        #expect(retained.outputTokens == 40)
        #expect(retained.chargeUSD == Decimal(string: "0.0042"))
    }

    @Test("A cloud answer keeps its key reference, and its charge comes again from its stored prices after a reopen")
    func cloudUsageIsPricedAgainAfterReopen() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let owner = try await fixture.repository.read(spaceID: space).basis.principal
        let model = "gpt-6.1-terra"
        let credential = try CredentialReference(
            serviceID: NativeAIProvider.openAI.serviceID, owner: owner, authentication: .userAPIKey)
        let info = NativeAnalysisModelInfo(
            modelID: model, contextSize: nil, runtime: "Synthetic cloud runtime", provider: .openAI,
            keyHandle: credential.handle, keyOrigin: .pasted)
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let prepared = try await NativeAnalysisService(
            repository: fixture.repository, model: ArchiveReadinessModel(info: info), history: history, now: Date.init
        ).prepare(cloudRequest(fixture, owner: owner, model: model, credential: credential))
        let usage = NativeAIUsage(inputTokens: 2000, outputTokens: 1000)
            .priced(NativeAIPriceList.pricing(provider: .openAI, model: model))
        #expect(usage.chargeUSD == Decimal(string: "0.007"))
        let selection = NativeAnalysisSelection(
            reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]), usage: usage)
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        #expect(rows.first?.prepared.model.provider == .openAI)
        #expect(rows.first?.prepared.model.keyHandle == credential.handle)
        #expect(rows.first?.prepared.model.keyOrigin == .pasted)
        #expect(rows.first?.selection?.usage?.reportedCostUSD == nil)
        #expect(rows.first?.selection?.usage?.chargeUSD == Decimal(string: "0.007"))
    }

    @Test("A charge calculated at model-list prices stays with its prices across a history reopen")
    func modelListChargeSurvivesReopen() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let owner = try await fixture.repository.read(spaceID: space).basis.principal
        let model = "gpt-6.1-terra"
        let credential = try CredentialReference(
            serviceID: NativeAIProvider.openAI.serviceID, owner: owner, authentication: .userAPIKey)
        let info = NativeAnalysisModelInfo(
            modelID: model, contextSize: nil, runtime: "Synthetic cloud runtime", provider: .openAI,
            keyHandle: credential.handle, keyOrigin: .pasted)
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let prepared = try await NativeAnalysisService(
            repository: fixture.repository, model: ArchiveReadinessModel(info: info), history: history, now: Date.init
        ).prepare(cloudRequest(fixture, owner: owner, model: model, credential: credential))
        let listed = try #require(
            NativeAIPricing(
                prompt: "0.000003", completion: "0.000004", listedAt: Date(timeIntervalSince1970: 1_790_000_000)))
        let usage = NativeAIUsage(inputTokens: 2000, outputTokens: 1000).priced(listed)
        #expect(usage.chargeUSD == Decimal(string: "0.01"))
        let selection = NativeAnalysisSelection(
            reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]), usage: usage)
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let rows = try await reopened.records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        #expect(rows.first?.selection?.usage?.chargeUSD == Decimal(string: "0.01"))
        #expect(rows.first?.selection?.usage?.calculatedFrom == listed)
    }

    @Test("A usage that no price priced stays without a charge, also when the table knows the model")
    func unpricedUsageStaysUnpriced() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let owner = try await fixture.repository.read(spaceID: space).basis.principal
        let model = "gpt-6.1-terra"
        let credential = try CredentialReference(
            serviceID: NativeAIProvider.openAI.serviceID, owner: owner, authentication: .userAPIKey)
        let info = NativeAnalysisModelInfo(
            modelID: model, contextSize: nil, runtime: "Synthetic cloud runtime", provider: .openAI,
            keyHandle: credential.handle, keyOrigin: .pasted)
        let history = try SwiftDataAnalysisHistoryStore(
            storeURL: fixture.directory.appending(path: "analysis.sqlite"), spaceID: space)
        let prepared = try await NativeAnalysisService(
            repository: fixture.repository, model: ArchiveReadinessModel(info: info), history: history, now: Date.init
        ).prepare(cloudRequest(fixture, owner: owner, model: model, credential: credential))
        let selection = NativeAnalysisSelection(
            reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]),
            usage: NativeAIUsage(inputTokens: 2000, outputTokens: 1000))
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        #expect(completed.selection?.usage?.chargeUSD == nil)
    }

    @Test("A withheld reply keeps the usage that the provider reported, across a history reopen")
    func withheldUsageSurvivesReopen() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let prepared = try await prepare(fixture, history: history)
        let usage = NativeAIUsage(inputTokens: 120, outputTokens: 40, reportedCostUSD: "0.0042")
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let failed = try await history.save(
            .init(prepared: prepared, state: .failed, failure: .staleReview, withheldUsage: usage),
            expectedRevision: started.revision)
        let rows = try await SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space).records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [failed])
        #expect(rows.first?.selection == nil)
        #expect(rows.first?.usage?.chargeUSD == Decimal(string: "0.0042"))
        #expect(throws: NativeAnalysisFailure.invalidOutput) {
            try NativeAnalysisRecord(prepared: prepared, state: .generating, withheldUsage: usage).validate()
        }
    }

    @Test("A usage that reports nothing is saved as it is")
    func emptyReportedUsageIsSaved() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space)
        let prepared = try await prepare(fixture, history: history)
        let selection = NativeAnalysisSelection(
            reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]),
            usage: NativeAIUsage(inputTokens: nil, outputTokens: nil))
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        let completed = try await history.save(
            .init(prepared: prepared, state: .validated, selection: selection), expectedRevision: started.revision)
        let rows = try await SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: space).records(
            spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID)
        #expect(rows == [completed])
        #expect(rows.first?.state == .validated)
    }

    @Test("A stored credential with an unknown or missing kind of sign-in is refused")
    func unknownCredentialAuthenticationIsRefused() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let space = fixture.request.run.metadata.spaceID
        let owner = try await fixture.repository.read(spaceID: space).basis.principal
        let credential = try CredentialReference(
            serviceID: NativeAIProvider.openAI.serviceID, owner: owner, authentication: .userAPIKey)
        let request = try cloudRequest(fixture, owner: owner, model: "gpt-6.1-terra", credential: credential)
        let wire = AnalysisWireRequest(request)
        #expect(try WireArchiveJSON.roundTrip(wire).value() == request)
        for kind in ["passkey", "oauht", ""] {
            let damaged = try WireArchiveJSON.replacing(["credentialAuthentication"], with: kind, in: wire)
            #expect(throws: LedgerPersistenceError.invalidArchive, "\(kind)") { try damaged.value() }
        }
        let local = AnalysisWireRequest(fixture.request)
        let stray = try WireArchiveJSON.replacing(["credentialAuthentication"], with: "oauth", in: local)
        #expect(throws: LedgerPersistenceError.invalidArchive) { try stray.value() }
    }

    @Test("A run of a periodic review keeps its review and period")
    func reviewMarkRoundTrips() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let base = fixture.request
        let mark = NativeAIReviewMark(policy: UUID(), period: try FinancialDate(year: 2026, month: 9, day: 1))
        let request = NativeAccountAnalysisRequest(
            run: base.run, authorization: base.authorization, selectedUnits: base.selectedUnits, cutoff: base.cutoff,
            language: base.language, spending: base.spending, conversation: base.conversation, review: mark)
        #expect(try WireArchiveJSON.roundTrip(AnalysisWireRequest(request)).value() == request)
        #expect(try WireArchiveJSON.roundTrip(AnalysisWireRequest(base)).value().review == nil)
    }

    @Test("An archived analysis record with a changed model route or code is refused")
    func damagedRecordIsRefused() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let history = try SwiftDataAnalysisHistoryStore(
            storeURL: fixture.directory.appending(path: "analysis.sqlite"),
            spaceID: fixture.request.run.metadata.spaceID)
        let prepared = try await prepare(fixture, history: history)
        let failed = NativeAnalysisRecord(prepared: prepared, state: .failed, failure: .timedOut)
        let wire = AnalysisWireRecord(failed)
        #expect(try WireArchiveJSON.roundTrip(wire).value() == failed)
        let edits: [([String], Any)] = [
            (["format"], 2), (["contextSize"], 0), (["runtime"], "  "), (["model"], "synthetic-unrouted-model"),
            (["provider"], "examplecloud"), (["failure"], "solarFlare"), (["state"], "paused"),
        ]
        for (path, value) in edits {
            let damaged = try WireArchiveJSON.replacing(path, with: value, in: wire)
            #expect(throws: LedgerPersistenceError.invalidArchive, "\(path)") { try damaged.value() }
        }
    }

    @Test("The records and categories that a question sent return exactly")
    func conversationContextReturnsExactly() throws {
        let space = SpaceID()
        let category = ScopedReference<VeyrandiCore.Category>(spaceID: space, id: .init())
        let context = NativeConversationContext(
            thread: [.init(question: "Why?", answer: "Rent rose.")],
            records: [
                .init(
                    id: "r1", event: .init(spaceID: space, id: .init()), revision: .init(3),
                    date: try FinancialDate(year: 2026, month: 11, day: 5), amount: try Money("12.40", currency: .eur),
                    counterparty: "Synthetic shop", category: category),
                .init(
                    id: "r2", event: .init(spaceID: space, id: .init()), revision: .init(1),
                    date: try FinancialDate(year: 2026, month: 11, day: 6), amount: try Money("-1", currency: .usd),
                    counterparty: nil, category: nil),
            ],
            categories: [.init(id: "k1", category: category, name: "Food")],
            budgets: [
                .init(
                    id: "b1", budget: .init(spaceID: space, id: .init()), name: "Food",
                    period: try .init(
                        start: FinancialDate(year: 2026, month: 11, day: 1),
                        end: FinancialDate(year: 2026, month: 11, day: 30)),
                    limit: try Money("150.00", currency: .eur), spent: try Money("12.40", currency: .eur))
            ],
            subscriptions: [
                .init(
                    id: "s1", name: "Music", date: try FinancialDate(year: 2026, month: 11, day: 20),
                    amount: try Money("9.99", currency: .eur))
            ],
            planned: [
                .init(
                    id: "p1", name: "Rent", date: try FinancialDate(year: 2026, month: 12, day: 1),
                    amount: try Money("800.00", currency: .eur))
            ])
        let data = try JSONEncoder().encode(AnalysisWireConversation(context))
        let decoded = try JSONDecoder().decode(AnalysisWireConversation.self, from: data)
        #expect(try decoded.value(spaceID: space) == context)
    }

    @Test("Each balance basis of an analysis fact returns from the archive")
    func factBalanceBasesReturnExactly() throws {
        let fixture = try NativeLedgerFixture()
        let facts: [NativeAnalysisFact] = try [
            .init(
                unit: fixture.sourceUnit, accountName: "Source", balance: .anchored(Money("398", currency: .eur)),
                deficit: nil),
            .init(
                unit: fixture.destinationUnit, accountName: "Destination", balance: .unknownBeforeOpening,
                deficit: nil),
            .init(
                unit: fixture.sourceUnit, accountName: "Source", balance: .unavailableOpening,
                deficit: Money("5.10", currency: .eur)),
        ]
        for fact in facts {
            #expect(try WireArchiveJSON.roundTrip(AnalysisWireFact(fact)).value() == fact)
        }
    }

    @Test("An archived analysis fact whose balance kind and money disagree is refused")
    func inconsistentFactIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let money = try WireArchiveJSON.object(LedgerWireMoney(try Money("1", currency: .eur)))
        let anchored = AnalysisWireFact(
            .init(
                unit: fixture.sourceUnit, accountName: "Source", balance: .anchored(try Money("398", currency: .eur)),
                deficit: nil))
        let early = AnalysisWireFact(
            .init(unit: fixture.sourceUnit, accountName: "Source", balance: .unknownBeforeOpening, deficit: nil))
        let missing = AnalysisWireFact(
            .init(unit: fixture.sourceUnit, accountName: "Source", balance: .unavailableOpening, deficit: nil))
        let damaged = try [
            WireArchiveJSON.replacing(["money"], with: nil, in: anchored),
            WireArchiveJSON.replacing(["money"], with: money, in: early),
            WireArchiveJSON.replacing(["money"], with: money, in: missing),
            WireArchiveJSON.replacing(["kind"], with: "estimated", in: anchored),
        ]
        for fact in damaged {
            #expect(throws: LedgerPersistenceError.invalidArchive) { try fact.value() }
        }
    }

    private func cloudRequest(
        _ fixture: NativeAnalysisDiskFixture, owner: EntityID<LocalIdentity>, model: String,
        credential: CredentialReference
    ) throws -> NativeAccountAnalysisRequest {
        let base = fixture.request, cloud = NativeAIProvider.openAI
        let space = base.run.metadata.spaceID, payer = ServicePayer.userAccount(owner), now = Date()
        let recipients = cloud.recipients(model: model)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: space)
        let consent = ConsentScope(
            owner: owner,
            terms: try .init(
                scope: scope, recipients: recipients, funding: payer,
                validity: GrantValidity(issuedAt: now.addingTimeInterval(-60), expiresAt: now.addingTimeInterval(3600))
            ))
        let provider = try ProviderProfile(
            serviceID: cloud.serviceID, label: cloud.name, route: cloud.route, credential: credential)
        let profile = try AIProfile(provider: provider.id, modelID: model, funding: payer)
        let conversation = AIConversation(metadata: base.run.metadata, profile: profile.id, consent: consent.id)
        let run = try AnalysisRun(
            metadata: base.run.metadata, conversation: .init(spaceID: space, id: conversation.id),
            request: .init(scope: scope, recipients: recipients, funding: payer))
        return .init(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: base.selectedUnits, cutoff: base.cutoff, conversation: base.conversation)
    }

    private func prepare(
        _ fixture: NativeAnalysisDiskFixture, history: SwiftDataAnalysisHistoryStore
    ) async throws -> NativeAnalysisPrepared {
        let service = NativeAnalysisService(
            repository: fixture.repository, model: ArchiveReadinessModel(), history: history, now: Date.init)
        return try await service.prepare(fixture.request)
    }
}

private struct ArchiveReadinessModel: NativeAnalysisModel {
    var info = NativeAnalysisModelInfo(contextSize: 4096, runtime: "Synthetic archive runtime")
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness { .available(info) }
    func converse(_ input: NativeConversationInput) throws -> NativeAnalysisSelection {
        throw NativeAnalysisFailure.generationFailed
    }
}
