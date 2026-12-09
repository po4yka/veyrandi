import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisAuthorityTests {
    @Test(arguments: [NativeAnalysisFailure.ineligible, .disabled, .resourcesNotReady, .unsupportedLanguage])
    func exactUnavailableStateNeverDispatches(_ reason: NativeAnalysisFailure) async throws {
        let fixture = try AnalysisPreparationFixture(), model = UnavailableAnalysisModel(reason)
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: ExecutionHistory(), now: Date.init)
        await #expect(throws: reason) { try await service.prepare(fixture.request) }
        #expect(await model.calls == 0)
    }

    @Test(arguments: [true, false])
    func revokedOrExpiredConsentCannotDispatch(_ revoked: Bool) async throws {
        let fixture = try AnalysisPreparationFixture(), original = fixture.request, model = ExecutionModel()
        let consent = original.authorization.consent
        let now = Date()
        let replacement = ConsentScope(
            id: consent.id, owner: consent.owner,
            terms: try .init(
                scope: consent.terms.scope, recipients: [], funding: .application,
                validity: GrantValidity(
                    issuedAt: now.addingTimeInterval(-600), expiresAt: now.addingTimeInterval(revoked ? 600 : -300))),
            revoked: revoked)
        let request = NativeAccountAnalysisRequest(
            run: original.run,
            authorization: .init(
                consent: replacement, conversation: original.authorization.conversation,
                profile: original.authorization.profile, provider: original.authorization.provider),
            selectedUnits: original.selectedUnits, cutoff: original.cutoff,
            conversation: original.conversation)
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: ExecutionHistory(), now: Date.init)
        await #expect(throws: NativeAnalysisFailure.invalidConsent) { try await service.prepare(request) }
        #expect(await model.calls == 0)
    }

    @Test func preparedHeaderCannotInventAnAcceptedBalance() async throws {
        let fixture = try AnalysisPreparationFixture(), model = ExecutionModel()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: ExecutionHistory(), now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let fact = try #require(prepared.facts.first)
        let forgedFact = NativeAnalysisFact(
            unit: fact.unit, accountName: fact.accountName,
            balance: .anchored(try Money("999.99", currency: .eur)), deficit: try Money("0", currency: .eur),
            snapshotID: fact.snapshotID)
        let forged = NativeAnalysisPrepared(
            request: prepared.request, source: prepared.source, facts: [forgedFact],
            capturedAt: prepared.capturedAt, manifestID: prepared.manifestID, model: prepared.model,
            spending: prepared.spending, conversation: prepared.conversation)
        _ = try forged.validatedContext()
        await #expect(throws: NativeAnalysisFailure.staleReview) { try await service.perform(forged) }
        #expect(await model.calls == 0)
    }

    @Test func incompatibleModelOutputRetainsFailureWithoutAcceptedNarrative() async throws {
        let fixture = try AnalysisPreparationFixture(), model = InvalidAnalysisModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        guard case .saved(let failed, .current) = try await service.perform(prepared) else {
            Issue.record("Failure receipt lost"); return
        }
        #expect(failed.state == .failed)
        #expect(failed.failure == .invalidOutput)
        #expect(failed.selection == nil)
        #expect(failed.prepared == prepared)
        #expect(await model.calls == 1)
    }
}

private actor UnavailableAnalysisModel: NativeAnalysisModel {
    let reason: NativeAnalysisFailure
    private(set) var calls = 0
    init(_ reason: NativeAnalysisFailure) { self.reason = reason }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness { .unavailable(reason) }
    func converse(_ input: NativeConversationInput) throws -> NativeAnalysisSelection {
        calls += 1; throw NativeAnalysisFailure.generationFailed
    }
}

private actor InvalidAnalysisModel: NativeAnalysisModel {
    private(set) var calls = 0
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled invalid output"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        calls += 1
        return .init(reply: .init(sentences: []))
    }
}
