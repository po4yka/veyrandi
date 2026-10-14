import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisPreparationTests {
    @Test func consentedPreparationUsesExactTrustedAccountFactsWithoutModelDispatch() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = PreparationModel()
        let service = NativeAnalysisService(
            repository: PreparationRepository(fixture.read), model: model, history: PreparationHistory())
        let prepared = try await service.prepare(fixture.request)
        #expect(prepared.source == fixture.read.basis)
        #expect(prepared.facts.count == 1)
        #expect(prepared.facts.first?.balance == .anchored(try Money("100.25", currency: .eur)))
        #expect(prepared.modelInput.facts.first?.kind == .balance)
        #expect(await model.calls == 0)
    }
}

struct AnalysisPreparationFixture {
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

private actor PreparationRepository: LedgerRepository {
    let value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("read-only test repository")
    }
}

private actor PreparationModel: NativeAnalysisModel {
    private(set) var calls = 0
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled test boundary"))
    }
    func generate(_ input: NativeAnalysisModelInput) throws -> NativeAnalysisSelection {
        calls += 1
        throw NativeAnalysisFailure.generationFailed
    }
}

private actor PreparationHistory: NativeAnalysisHistoryStore {
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] { [] }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord {
        throw DomainValidationError.invalidState("test unavailable history")
    }
}
