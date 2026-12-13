import Foundation
import VeyrandiApplication
import VeyrandiCore

struct AnalysisWireScope: Codable {
    private static let domainNames: [String: FinancialDomain] = [
        "accounts": .accounts, "activity": .activity, "budgets": .budgets,
        "obligations": .obligations, "subscriptions": .subscriptions, "goals": .goals,
        "plans": .plans, "debt": .debt, "investments": .investments,
        "lifeTools": .lifeTools, "statistics": .statistics, "attachments": .attachments,
    ]
    let spaces: [UUID]
    let domains: [String]
    let start: LedgerWireDay?
    let end: LedgerWireDay?
    let documents: Bool
    init(_ value: AnalysisScope) {
        spaces = value.spaces.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        domains = Self.domainNames.filter { value.domains.contains($0.value) }.map(\.key).sorted()
        start = value.period.map { .init($0.start) }; end = value.period.map { .init($0.end) }
        documents = value.includesPrivateDocuments
    }
    func value() throws -> AnalysisScope {
        guard Set(spaces).count == spaces.count, Set(domains).count == domains.count else {
            throw LedgerPersistenceError.invalidArchive
        }
        let known = Self.domainNames
        let resolved = try domains.map {
            guard let value = known[$0] else { throw LedgerPersistenceError.invalidArchive }
            return value
        }
        let period: FinancialDateRange?
        if let start, let end {
            period = try .init(start: start.value(), end: end.value())
        } else {
            guard start == nil, end == nil else { throw LedgerPersistenceError.invalidArchive }
            period = nil
        }
        return try .init(
            spaces: Set(spaces.map { SpaceID($0) }), domains: Set(resolved), period: period,
            includesPrivateDocuments: documents)
    }
}

struct AnalysisWireRequest: Codable {
    let runID: UUID
    let runMetadata: LedgerWireMetadata
    let runState: String
    let runScope: AnalysisWireScope
    let conversationID: UUID
    let conversationMetadata: LedgerWireMetadata
    let consentID: UUID
    let consentOwner: UUID
    let consentScope: AnalysisWireScope
    let consentIssued: Date
    let consentExpires: Date?
    let consentRevoked: Bool
    let providerID: UUID
    let providerService: String
    let providerLabel: String
    let providerRoute: String
    let recipients: [String]
    let userFunded: Bool
    let credentialHandle: UUID?
    let credentialAuthentication: String?
    let profileID: UUID
    let modelID: String
    let units: [UUID]
    let cutoff: LedgerWireDay
    let language: String
    let spending: AnalysisWireSpendingRequest
    let conversation: String
    let reviewPolicy: UUID?
    let reviewPeriod: LedgerWireDay?

    init(_ value: NativeAccountAnalysisRequest) {
        let auth = value.authorization
        runID = value.run.id.rawValue; runMetadata = .init(value.run.metadata)
        runState = AnalysisWireState.name(value.run.runState); runScope = .init(value.run.request.scope)
        conversationID = auth.conversation.id.rawValue; conversationMetadata = .init(auth.conversation.metadata)
        consentID = auth.consent.id.rawValue; consentOwner = auth.consent.owner.rawValue
        consentScope = .init(auth.consent.terms.scope); consentIssued = auth.consent.terms.validity.issuedAt
        consentExpires = auth.consent.terms.validity.expiresAt; consentRevoked = auth.consent.revoked
        providerID = auth.provider.id.rawValue; providerService = auth.provider.serviceID
        providerLabel = auth.provider.label
        switch auth.provider.route {
        case .local: providerRoute = "local"
        case .direct: providerRoute = "direct"
        case .providerHosted: providerRoute = "provider-hosted"
        }
        recipients = value.run.request.recipients.sorted()
        userFunded = value.run.request.funding != .application
        credentialHandle = auth.provider.credential?.handle
        credentialAuthentication = auth.provider.credential.map {
            switch $0.authentication {
            case .nativeOAuth: "oauth"
            case .userAPIKey: "api-key"
            case .appAttest: "app-attest"
            case .localOnly: "local-only"
            }
        }
        profileID = auth.profile.id.rawValue; modelID = auth.profile.modelID
        units = value.selectedUnits.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        cutoff = .init(value.cutoff); language = value.language.rawValue
        spending = .init(value.spending)
        conversation = value.conversation.question
        reviewPolicy = value.review?.policy; reviewPeriod = value.review.map { .init($0.period) }
    }

    private func review() throws -> NativeAIReviewMark? {
        switch (reviewPolicy, reviewPeriod) {
        case (nil, nil): return nil
        case (let policy?, let period?): return .init(policy: policy, period: try period.value())
        default: throw LedgerPersistenceError.invalidArchive
        }
    }

    private func serviceRoute() throws -> ServiceRoute {
        switch providerRoute {
        case "local": return .local
        case "direct": return .direct
        case "provider-hosted": return .providerHosted
        default: throw LedgerPersistenceError.invalidArchive
        }
    }

    private func credentialReference(owner: EntityID<LocalIdentity>) throws -> CredentialReference? {
        switch (credentialHandle, credentialAuthentication) {
        case (nil, nil): return nil
        case (let handle?, let name?):
            let authentication: ServiceAuthentication
            switch name {
            case "oauth": authentication = .nativeOAuth
            case "api-key": authentication = .userAPIKey
            case "app-attest": authentication = .appAttest
            case "local-only": authentication = .localOnly
            default: throw LedgerPersistenceError.invalidArchive
            }
            return try CredentialReference(
                handle: handle, serviceID: providerService, owner: owner, authentication: authentication)
        default: throw LedgerPersistenceError.invalidArchive
        }
    }

    func value() throws -> NativeAccountAnalysisRequest {
        guard let language = NativeAnalysisLanguage(rawValue: language),
            Set(units).count == units.count
        else { throw LedgerPersistenceError.invalidArchive }
        let owner = EntityID<LocalIdentity>(consentOwner)
        let funding: ServicePayer = userFunded ? .userAccount(owner) : .application
        let route = try serviceRoute()
        let credential = try credentialReference(owner: owner)
        let provider = try ProviderProfile(
            id: .init(providerID), serviceID: providerService, label: providerLabel, route: route,
            credential: credential)
        let profile = try AIProfile(id: .init(profileID), provider: provider.id, modelID: modelID, funding: funding)
        let consent = ConsentScope(
            id: .init(consentID), owner: owner,
            terms: try .init(
                scope: consentScope.value(), recipients: Set(recipients), funding: funding,
                validity: GrantValidity(issuedAt: consentIssued, expiresAt: consentExpires)), revoked: consentRevoked)
        let conversation = AIConversation(
            id: .init(conversationID), metadata: try conversationMetadata.value(), profile: profile.id,
            consent: consent.id)
        let metadata = try runMetadata.value()
        let run = try AnalysisRun(
            id: .init(runID), metadata: metadata,
            conversation: .init(spaceID: metadata.spaceID, id: conversation.id),
            request: .init(scope: runScope.value(), recipients: Set(recipients), funding: funding),
            runState: AnalysisWireState.value(runState))
        return try .init(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: Set(units.map { .init($0) }), cutoff: cutoff.value(), language: language,
            spending: spending.value(), conversation: .init(question: self.conversation), review: review())
    }
}

struct AnalysisWireSpendingRequest: Codable {
    struct Work: Codable {
        let cost: LedgerWireMoney
        let hours: String
        let gross: Bool
        let converted: Bool
        let rounded: Bool
    }

    enum Period: Codable {
        case month
        case days(Int)
        case since(LedgerWireDay)
        case weeks(ending: LedgerWireDay, includesImported: Bool, category: UUID?)
        case work(LedgerWireDay, LedgerWireDay, Work)
        case subscriptionYear(LedgerWireDay, LedgerWireDay)
    }
    let period: Period
    let currency: String?
    let rates: [LedgerWireRate]

    init(_ value: NativeSpendingRequest) {
        period =
            switch value.period {
            case .month: .month
            case .days(let count): .days(count)
            case .since(let day): .since(.init(day))
            case .weeks(let end, let imported, let category):
                .weeks(ending: .init(end), includesImported: imported, category: category?.rawValue)
            case .work(let range, let work):
                .work(
                    .init(range.start), .init(range.end),
                    .init(
                        cost: .init(work.cost), hours: work.hours.canonicalString, gross: work.pay == .gross,
                        converted: work.converted, rounded: work.rounded))
            case .subscriptionYear(let range): .subscriptionYear(.init(range.start), .init(range.end))
            }
        currency = value.currency?.code; rates = value.rates.map(LedgerWireRate.init)
    }

    func value() throws -> NativeSpendingRequest {
        let period: NativeSpendingRequest.Period =
            switch self.period {
            case .month: .month
            case .days(let count): .days(count)
            case .since(let day): .since(try day.value())
            case .weeks(let end, let imported, let category):
                .weeks(ending: try end.value(), includesImported: imported, category: category.map { .init($0) })
            case .work(let start, let end, let work):
                .work(
                    try .init(start: start.value(), end: end.value()),
                    try .init(
                        cost: work.cost.value(), hours: ExactDecimal(work.hours), pay: work.gross ? .gross : .net,
                        converted: work.converted, rounded: work.rounded))
            case .subscriptionYear(let start, let end):
                .subscriptionYear(try .init(start: start.value(), end: end.value()))
            }
        return .init(
            period: period, currency: try currency.map { try Currency(code: $0) },
            rates: try rates.map { try $0.value() })
    }
}

enum AnalysisWireState {
    static func name(_ value: AnalysisRunState) -> String {
        switch value {
        case .preparing: "preparing"
        case .authorized: "authorized"
        case .generating: "generating"
        case .provisional: "provisional"
        case .validated: "validated"
        case .refused: "refused"
        case .failed: "failed"
        case .cancelled: "cancelled"
        case .unknown: "unknown"
        }
    }
    static func value(_ name: String) throws -> AnalysisRunState {
        switch name {
        case "preparing": .preparing
        case "authorized": .authorized
        case "generating": .generating
        case "provisional": .provisional
        case "validated": .validated
        case "refused": .refused
        case "failed": .failed
        case "cancelled": .cancelled
        case "unknown": .unknown
        default: throw LedgerPersistenceError.invalidArchive
        }
    }
}
