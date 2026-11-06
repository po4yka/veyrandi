#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeAnalysisConsent {
        /// Called only by the affirmative account-context review command. The route is the model that the
        /// readiness check reported; a cloud route names its recipients and the person's own account as payer.
        static func request(  // swiftlint:disable:this function_parameter_count
            read: FinancialEngineRead, units: Set<EntityID<AccountUnit>>, cutoff: FinancialDate,
            language: NativeAnalysisLanguage, question: NativeAnalysisQuestion, model: NativeAnalysisModelInfo,
            spending: NativeSpendingRequest? = nil, conversation asked: NativeConversationRequest? = nil,
            thread: EntityID<AIConversation>? = nil
        ) throws -> NativeAccountAnalysisRequest {
            let now = Date(), space = read.basis.spaceID, principal = read.basis.principal
            let metadata = try RecordMetadata(spaceID: space, createdAt: now)
            // The spending question also reads activity, so its scope names that domain.
            let scope = try question.scope(spaceID: space, cutoff: cutoff)
            let funding: ServicePayer = model.provider == nil ? .application : .userAccount(principal)
            let recipients = model.recipients
            let consent = ConsentScope(
                owner: principal,
                terms: try .init(
                    scope: scope, recipients: recipients, funding: funding,
                    validity: GrantValidity(issuedAt: now, expiresAt: now.addingTimeInterval(600))))
            let provider = try providerProfile(model, owner: principal)
            let profile = try AIProfile(provider: provider.id, modelID: model.modelID, funding: funding)
            // A follow-up keeps the thread identity with its own consent, so a thread gives no standing permission.
            let conversation = AIConversation(
                id: thread ?? .init(), metadata: metadata, profile: profile.id, consent: consent.id)
            let run = try AnalysisRun(
                metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
                request: .init(scope: scope, recipients: recipients, funding: funding))
            return .init(
                run: run,
                authorization: .init(
                    consent: consent, conversation: conversation, profile: profile, provider: provider),
                selectedUnits: units, cutoff: cutoff, language: language, question: question, spending: spending,
                conversation: asked)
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
            return try? .init(year: year, month: month, day: day)
        }
    }
#endif
