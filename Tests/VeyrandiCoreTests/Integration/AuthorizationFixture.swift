import Foundation
import VeyrandiCore

/// Synthetic records that authorize one AI run.
struct AuthorizationFixture {
    let spaceID = SpaceID()
    let principal: EntityID<LocalIdentity>
    let consent: ConsentScope
    let provider: ProviderProfile
    let profile: AIProfile
    let conversation: AIConversation
    let run: AnalysisRun
    let instant = Date(timeIntervalSince1970: 200)

    init(
        runState: AnalysisRunState = .preparing, runLifecycle: LifecycleState = .active,
        conversationLifecycle: LifecycleState = .active, route: ServiceRoute = .providerHosted,
        recipients: Set<String> = ["provider"], requestFunding: ServicePayer = .application,
        profileFunding: ServicePayer? = nil, principal: EntityID<LocalIdentity> = .init(),
        credentialOwner: EntityID<LocalIdentity>? = nil,
        consentOwner: EntityID<LocalIdentity>? = nil
    ) throws {
        self.principal = principal
        let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
        let terms = try ConsentTerms(
            scope: scope, recipients: ["provider"], funding: requestFunding,
            validity: .init(issuedAt: Date(timeIntervalSince1970: 100)))
        consent = ConsentScope(owner: consentOwner ?? principal, terms: terms)
        let credential = try credentialOwner.map {
            try CredentialReference(serviceID: "provider", owner: $0, authentication: .userAPIKey)
        }
        provider = try ProviderProfile(
            serviceID: "provider", label: "Synthetic", route: route, credential: credential)
        profile = try AIProfile(
            provider: provider.id, modelID: "model-1", funding: profileFunding ?? requestFunding)
        let created = Date(timeIntervalSince1970: 50)
        conversation = AIConversation(
            metadata: try RecordMetadata.fixture(spaceID: spaceID, createdAt: created, state: conversationLifecycle),
            profile: profile.id, consent: consent.id)
        run = try AnalysisRun(
            metadata: RecordMetadata.fixture(spaceID: spaceID, createdAt: created, state: runLifecycle),
            conversation: .init(spaceID: spaceID, id: conversation.id),
            request: .init(scope: scope, recipients: recipients, funding: requestFunding), runState: runState)
    }

    func validate(
        consent override: ConsentScope? = nil, profile otherProfile: AIProfile? = nil,
        provider otherProvider: ProviderProfile? = nil, principal otherPrincipal: EntityID<LocalIdentity>? = nil
    ) throws {
        try run.validate(
            .init(
                consent: override ?? consent, conversation: conversation, profile: otherProfile ?? profile,
                provider: otherProvider ?? provider),
            principal: otherPrincipal ?? principal, at: instant)
    }
}
