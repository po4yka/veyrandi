#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeAnalysisConsent {
        /// Called only by the affirmative account-context review command.
        static func request(
            read: FinancialEngineRead, units: Set<EntityID<AccountUnit>>, cutoff: FinancialDate,
            language: NativeAnalysisLanguage, question: NativeAnalysisQuestion
        ) throws -> NativeAccountAnalysisRequest {
            let now = Date(), space = read.basis.spaceID
            let metadata = try RecordMetadata(spaceID: space, createdAt: now)
            let scope = try AnalysisScope(spaces: [space], domains: [.accounts])
            let consent = ConsentScope(
                owner: read.basis.principal,
                terms: try .init(
                    scope: scope, recipients: [], funding: .application,
                    validity: GrantValidity(issuedAt: now, expiresAt: now.addingTimeInterval(600))))
            let provider = try ProviderProfile(serviceID: "apple.on-device", label: "On device", route: .local)
            let profile = try AIProfile(
                provider: provider.id, modelID: NativeAnalysisModelInfo.onDeviceModelID, funding: .application)
            let conversation = AIConversation(metadata: metadata, profile: profile.id, consent: consent.id)
            let run = try AnalysisRun(
                metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
                request: .init(scope: scope, recipients: [], funding: .application))
            return .init(
                run: run,
                authorization: .init(
                    consent: consent, conversation: conversation, profile: profile, provider: provider),
                selectedUnits: units, cutoff: cutoff, language: language, question: question)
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
