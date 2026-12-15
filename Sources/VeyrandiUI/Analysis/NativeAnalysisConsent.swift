#if os(iOS) || os(macOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalysisConsentChoices {
        let units: Set<EntityID<AccountUnit>>
        let cutoff: FinancialDate
        let language: NativeAnalysisLanguage
        let model: NativeAnalysisModelInfo
        let spending: NativeSpendingRequest
        let instant: Date
        var domains: Set<NativeConversationDomain> = []
    }

    enum NativeAnalysisConsent {
        static func request(
            read: FinancialEngineRead, choices: NativeAnalysisConsentChoices,
            conversation asked: NativeConversationRequest, thread: EntityID<AIConversation>?,
            review: NativeAIReviewMark? = nil
        ) throws -> NativeAccountAnalysisRequest {
            let units = choices.units, cutoff = choices.cutoff, language = choices.language
            let model = choices.model, spending = choices.spending, domains = choices.domains
            let now = choices.instant
            let space = read.basis.spaceID, principal = read.basis.principal
            let metadata = try RecordMetadata(spaceID: space, createdAt: now)
            let scope = try NativeAccountAnalysisRequest.scope(
                spaceID: space, domains: domains, period: spending.period)
            let funding: ServicePayer = model.provider == nil ? .application : .userAccount(principal)
            let recipients = model.recipients
            let consent = ConsentScope(
                owner: principal,
                terms: try .init(
                    scope: scope, recipients: recipients, funding: funding,
                    validity: GrantValidity(issuedAt: now, expiresAt: now.addingTimeInterval(600))))
            let provider = try providerProfile(model, owner: principal)
            let profile = try AIProfile(provider: provider.id, modelID: model.modelID, funding: funding)
            let conversation = AIConversation(
                id: thread ?? .init(), metadata: metadata, profile: profile.id, consent: consent.id)
            let run = try AnalysisRun(
                metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
                request: .init(scope: scope, recipients: recipients, funding: funding))
            return .init(
                run: run,
                authorization: .init(
                    consent: consent, conversation: conversation, profile: profile, provider: provider),
                selectedUnits: units, cutoff: cutoff, language: language, spending: spending,
                conversation: asked, review: review)
        }

        private static func providerProfile(
            _ model: NativeAnalysisModelInfo, owner: EntityID<LocalIdentity>
        ) throws -> ProviderProfile {
            guard let cloud = model.provider else {
                return try ProviderProfile(
                    serviceID: NativeAnalysisModelInfo.onDeviceServiceID, label: "On device", route: .local)
            }
            guard let handle = model.keyHandle else { throw NativeAnalysisFailure.cloudNotConfigured }
            let credential = try CredentialReference(
                handle: handle, serviceID: cloud.serviceID, owner: owner,
                authentication: model.keyOrigin == .signIn ? .nativeOAuth : .userAPIKey)
            return try ProviderProfile(
                serviceID: cloud.serviceID, label: cloud.name, route: cloud.route, credential: credential)
        }

        static func day(_ date: Date) -> FinancialDate? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            let components = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = components.year, let month = components.month, let day = components.day else { return nil }
            return FinancialDate.ifValid(year: year, month: month, day: day)
        }
    }
#endif
