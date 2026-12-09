import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private let approvedKey = UUID()

private struct CloudRouteFixture {
    let read: FinancialEngineRead
    let unit: AccountUnit
    let owner: EntityID<LocalIdentity>
    let metadata: RecordMetadata
    let now = Date()

    init() throws {
        let space = SpaceID(), identity = try LocalIdentity(displayName: "Synthetic owner")
        owner = identity.id
        let cutoff = try FinancialDate(year: 2026, month: 9, day: 24)
        metadata = try RecordMetadata(spaceID: space, createdAt: now)
        let account = try Account(metadata: metadata, name: "Synthetic account", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100.25", currency: .eur), date: cutoff)
        let book = try LedgerBook(spaceID: space, accounts: [account], units: [unit], openings: [opening])
        read = try .init(
            ledger: book,
            basis: CalculationReadBasis(
                spaceID: space, principal: owner, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
    }

    func request(
        provider cloud: NativeAIProvider, model: String, payer: ServicePayer? = nil, recipients: Set<String>? = nil,
        credential: Bool = true
    ) throws -> NativeAccountAnalysisRequest {
        let space = read.basis.spaceID
        let payer = payer ?? .userAccount(owner)
        let recipients = recipients ?? cloud.recipients(model: model)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: space)
        let consent = ConsentScope(
            owner: owner,
            terms: try .init(
                scope: scope, recipients: recipients, funding: payer,
                validity: GrantValidity(
                    issuedAt: now.addingTimeInterval(-60), expiresAt: now.addingTimeInterval(3600))))
        let reference =
            try credential
            ? CredentialReference(
                handle: approvedKey, serviceID: cloud.serviceID, owner: owner, authentication: .userAPIKey) : nil
        let provider = try ProviderProfile(
            serviceID: cloud.serviceID, label: cloud.name, route: cloud.route, credential: reference)
        let profile = try AIProfile(provider: provider.id, modelID: model, funding: payer)
        let conversation = AIConversation(metadata: metadata, profile: profile.id, consent: consent.id)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
            request: .init(scope: scope, recipients: recipients, funding: payer))
        return .init(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: [unit.id], cutoff: try FinancialDate(year: 2026, month: 9, day: 24),
            conversation: .init(question: "How much?"))
    }

    func service(reporting info: NativeAnalysisModelInfo, prices: NativeAIPricing? = nil) -> NativeAnalysisService {
        NativeAnalysisService(
            repository: CloudRepository(read), model: CloudModel(info: info, prices: prices), history: CloudHistory(),
            now: Date.init)
    }
}

private actor CloudRepository: LedgerRepository {
    let value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("read-only test repository")
    }
}

private actor CloudModel: NativeAnalysisModel {
    let info: NativeAnalysisModelInfo
    let prices: NativeAIPricing?
    init(info: NativeAnalysisModelInfo, prices: NativeAIPricing?) { self.info = info; self.prices = prices }
    func pricing(model: String, provider: NativeAIProvider) -> NativeAIPricing? { prices }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness { .available(info) }
    func converse(_ input: NativeConversationInput) throws -> NativeAnalysisSelection {
        throw NativeAnalysisFailure.generationFailed
    }
}

private actor CloudHistory: NativeAnalysisHistoryStore {
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] { [] }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord { record }
}

private func info(_ provider: NativeAIProvider, _ model: String, key: UUID = approvedKey) -> NativeAnalysisModelInfo {
    .init(modelID: model, contextSize: 200_000, runtime: provider.name + " API", provider: provider, keyHandle: key)
}

struct NativeAnalysisCloudRouteTests {
    @Test(arguments: [
        (NativeAIProvider.openAI, "gpt-6.1-terra"), (.anthropic, "claude-haiku-5-5"),
        (.openRouter, "anthropic/claude-haiku-5-5"),
    ])
    func userFundedCloudRunWithNamedRecipientsIsPrepared(provider: NativeAIProvider, model: String) async throws {
        let fixture = try CloudRouteFixture()
        let prepared = try await fixture.service(reporting: info(provider, model))
            .prepare(fixture.request(provider: provider, model: model))
        #expect(prepared.model.provider == provider)
        #expect(try prepared.conversationInput.request().credentialHandle == approvedKey)
    }

    @Test func theRunKeepsTheEstimateAtThePricesOfItsReview() async throws {
        let fixture = try CloudRouteFixture()
        let model = "anthropic/claude-haiku-5-5"
        let listed = try #require(
            NativeAIPricing(prompt: "0.000001", completion: "0.000005", listedAt: fixture.now))
        let request = try fixture.request(provider: .openRouter, model: model)
        let prepared = try await fixture.service(reporting: info(.openRouter, model), prices: listed).prepare(request)
        let bytes = try #require(prepared.conversationInput.estimateBytes)
        #expect(
            prepared.estimateUSD
                == NativeAICostEstimate.maximum(
                    inputBytes: bytes, maxOutputTokens: NativeAIStructuredRequest.outputTokens, pricing: listed))
        let unpriced = try await fixture.service(reporting: info(.openRouter, model)).prepare(request)
        #expect(unpriced.estimateUSD == nil)
    }

    @Test func openRouterNamesTheUpstreamAuthor() {
        let routed = NativeAIProvider.openRouter.recipients(model: "openai/gpt-6.1-terra")
        #expect(routed == ["openrouter", "upstream:openai"])
        #expect(NativeAIProvider.anthropic.recipients(model: "claude-haiku-5-5") == ["anthropic"])
    }

    @Test func applicationPaidCloudRunIsRefused() async throws {
        let fixture = try CloudRouteFixture()
        let request = try fixture.request(provider: .openAI, model: "gpt-6.1-terra", payer: .application)
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await fixture.service(reporting: info(.openAI, "gpt-6.1-terra")).prepare(request)
        }
    }

    @Test func openRouterRunWithoutTheUpstreamRecipientIsRefused() async throws {
        let fixture = try CloudRouteFixture()
        let model = "anthropic/claude-haiku-5-5"
        let request = try fixture.request(provider: .openRouter, model: model, recipients: ["openrouter"])
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await fixture.service(reporting: info(.openRouter, model)).prepare(request)
        }
    }

    @Test func cloudRunWithoutAStoredKeyIsRefused() async throws {
        let fixture = try CloudRouteFixture()
        let request = try fixture.request(provider: .anthropic, model: "claude-haiku-5-5", credential: false)
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await fixture.service(reporting: info(.anthropic, "claude-haiku-5-5")).prepare(request)
        }
    }

    @Test func aRouteChangedBeforePreparationIsNotUsed() async throws {
        let fixture = try CloudRouteFixture()
        let request = try fixture.request(provider: .openAI, model: "gpt-6.1-terra")
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await fixture.service(reporting: info(.openAI, "gpt-6.1-terra", key: UUID())).prepare(request)
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await fixture.service(reporting: info(.anthropic, "gpt-6.1-terra")).prepare(request)
        }
        await #expect(throws: NativeAnalysisFailure.routeChanged) {
            try await fixture.service(reporting: info(.openAI, "gpt-6-astra")).prepare(request)
        }
    }
}
