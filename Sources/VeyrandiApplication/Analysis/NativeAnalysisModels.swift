public import Foundation
public import VeyrandiCore

public enum NativeAnalysisLanguage: String, Hashable, Sendable { case english = "en_US", russian = "ru_RU" }
public enum NativeAnalysisFailure: String, Error, Hashable, Sendable {
    case invalidScope, invalidConsent, staleReview, accessChanged, unsupportedLanguage
    case ineligible, disabled, resourcesNotReady, unknownUnavailable, capacityExceeded
    case invalidOutput, generationFailed, guardrail, refused, cancelled, alreadyInProgress, unknownOutcome
    case analysisOff, cloudNotConfigured, keyRejected, creditExhausted, rateLimited, timedOut, offline
    case modelUnavailable, providerFailed, routeChanged
    case answeredByAnotherModel
    case modelListOutdated
    case mixedCurrencies, missingExchangeRate
    case unverifiedAmount
    case threadChanged
    case planUsageUnavailable, planLimitReached
    case overLimit, limitUnchecked
}

extension NativeAnalysisFailure {
    public var mayHaveCharge: Bool {
        [.timedOut, .providerFailed, .invalidOutput, .answeredByAnotherModel].contains(self)
    }
}

public struct NativeAnalysisModelInfo: Hashable, Sendable {
    public static let onDeviceModelID = "apple.system.on-device"
    public static let onDeviceServiceID = "apple.on-device"
    public let modelID: String
    public let contextSize: Int?
    public let runtime: String
    public let provider: NativeAIProvider?
    public let keyHandle: UUID?
    public let keyOrigin: NativeAIKeyOrigin?
    public init(
        modelID: String = NativeAnalysisModelInfo.onDeviceModelID, contextSize: Int?, runtime: String,
        provider: NativeAIProvider? = nil, keyHandle: UUID? = nil, keyOrigin: NativeAIKeyOrigin? = nil
    ) {
        self.modelID = modelID; self.contextSize = contextSize; self.runtime = runtime; self.provider = provider
        self.keyHandle = keyHandle; self.keyOrigin = keyOrigin
    }

    public func sameRoute(as other: Self) -> Bool {
        modelID == other.modelID && provider == other.provider && keyHandle == other.keyHandle
    }
    public var serviceID: String { provider?.serviceID ?? Self.onDeviceServiceID }
    public var route: ServiceRoute { provider?.route ?? .local }
    public var recipients: Set<String> { provider?.recipients(model: modelID) ?? [] }
}

public enum NativeAnalysisReadiness: Hashable, Sendable {
    case available(NativeAnalysisModelInfo), unavailable(NativeAnalysisFailure)
}

public struct NativeAccountAnalysisRequest: Hashable, Sendable {
    public let run: AnalysisRun
    public let authorization: RunAuthorizationRecords
    public let selectedUnits: Set<EntityID<AccountUnit>>
    public let cutoff: FinancialDate
    public let language: NativeAnalysisLanguage
    public let spending: NativeSpendingRequest
    public let conversation: NativeConversationRequest
    public let review: NativeAIReviewMark?
    public init(
        run: AnalysisRun, authorization: RunAuthorizationRecords, selectedUnits: Set<EntityID<AccountUnit>>,
        cutoff: FinancialDate, language: NativeAnalysisLanguage = .english, spending: NativeSpendingRequest = .init(),
        conversation: NativeConversationRequest, review: NativeAIReviewMark? = nil
    ) {
        self.conversation = conversation; self.review = review
        self.run = run; self.authorization = authorization; self.selectedUnits = selectedUnits
        self.cutoff = cutoff; self.language = language; self.spending = spending
    }

    public static func scope(
        spaceID: SpaceID, domains: Set<NativeConversationDomain> = [], period: NativeSpendingRequest.Period = .month
    ) throws -> AnalysisScope {
        if let range = try period.cardRange {
            guard domains == (period.isForecast ? [.subscriptions] : []) else {
                throw NativeAnalysisFailure.invalidScope
            }
            let domain: FinancialDomain =
                if period.workComparison != nil { .lifeTools } else { period.isForecast ? .subscriptions : .activity }
            return try AnalysisScope(spaces: [spaceID], domains: [domain], period: range)
        }
        return try AnalysisScope(
            spaces: [spaceID], domains: Set(domains.map(\.financial)).union([.accounts, .activity]))
    }

    public var domains: Set<NativeConversationDomain> {
        Set(NativeConversationDomain.allCases.filter { run.request.scope.domains.contains($0.financial) })
    }
}

public enum NativeConversationDomain: String, CaseIterable, Hashable, Sendable {
    case budgets, subscriptions, planned

    public var financial: FinancialDomain {
        switch self {
        case .budgets: .budgets
        case .subscriptions: .subscriptions
        case .planned: .plans
        }
    }

    public var kinds: Set<NativeConversationValueKind> {
        switch self {
        case .budgets: [.budgetLimit, .budgetSpent]
        case .subscriptions: [.subscriptionCharge, .subscriptionYear, .subscriptionMonth]
        case .planned: [.plannedPayment]
        }
    }
}

public struct NativeAnalysisFact: Hashable, Sendable {
    public let unit: AccountUnit
    public let accountName: String
    public let balance: BalanceBasis
    public let deficit: Money?
    public let snapshotID: EntityID<CalculationSnapshot>
    public var id: String { unit.id.rawValue.uuidString }
    public init(
        unit: AccountUnit, accountName: String, balance: BalanceBasis, deficit: Money?,
        snapshotID: EntityID<CalculationSnapshot> = .init()
    ) {
        self.unit = unit; self.accountName = accountName; self.balance = balance
        self.deficit = deficit; self.snapshotID = snapshotID
    }
}

public struct NativeAnalysisSelection: Hashable, Sendable {
    public let reply: NativeConversationReply
    public let usage: NativeAIUsage?
    public init(reply: NativeConversationReply, usage: NativeAIUsage? = nil) {
        self.reply = reply; self.usage = usage
    }
}

public protocol NativeAnalysisModel: Sendable {
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection
    func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection
    func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing?
    func reviewsBeforeSending() async -> Bool
}

extension NativeAnalysisModel {
    public func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection {
        try await converse(input)
    }

    public func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing? { nil }

    public func reviewsBeforeSending() async -> Bool { true }
}

public struct NativeAnalysisPrepared: Hashable, Sendable {
    public let request: NativeAccountAnalysisRequest
    public let source: CalculationReadBasis
    public let facts: [NativeAnalysisFact]
    public let capturedAt: Date
    public let manifestID: EntityID<ContextManifest>
    public let model: NativeAnalysisModelInfo
    public let spending: NativeSpendingFacts
    public let conversation: NativeConversationContext
    public let estimateUSD: Decimal?
    public init(
        request: NativeAccountAnalysisRequest, source: CalculationReadBasis, facts: [NativeAnalysisFact],
        capturedAt: Date, manifestID: EntityID<ContextManifest> = .init(), model: NativeAnalysisModelInfo,
        spending: NativeSpendingFacts, conversation: NativeConversationContext, estimateUSD: Decimal? = nil
    ) {
        self.conversation = conversation; self.estimateUSD = estimateUSD
        self.request = request; self.source = source; self.facts = facts
        self.capturedAt = capturedAt; self.manifestID = manifestID; self.model = model; self.spending = spending
    }
}

public struct NativeAnalysisRecord: Hashable, Sendable {
    public let prepared: NativeAnalysisPrepared
    public let state: AnalysisRunState
    public let selection: NativeAnalysisSelection?
    public let failure: NativeAnalysisFailure?
    public let withheldUsage: NativeAIUsage?
    public let revision: Revision
    public init(
        prepared: NativeAnalysisPrepared, state: AnalysisRunState, selection: NativeAnalysisSelection? = nil,
        failure: NativeAnalysisFailure? = nil, withheldUsage: NativeAIUsage? = nil, revision: Revision = .initial
    ) {
        self.prepared = prepared; self.state = state; self.selection = selection
        self.failure = failure; self.withheldUsage = withheldUsage; self.revision = revision
    }

    public var usage: NativeAIUsage? { selection?.usage ?? withheldUsage }
}

public protocol NativeAnalysisHistoryStore: Sendable {
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) async throws
        -> [NativeAnalysisRecord]
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) async throws -> NativeAnalysisRecord
    func trash(runID: EntityID<AnalysisRun>, until: Date) async throws
    func restore(runID: EntityID<AnalysisRun>, at instant: Date) async throws
    func trashed(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID, at instant: Date) async throws
        -> [NativeTrashedAnalysisRun]
}

public struct NativeTrashedAnalysisRun: Hashable, Sendable {
    public static let days = 30
    public let record: NativeAnalysisRecord
    public let until: Date
    public init(record: NativeAnalysisRecord, until: Date) { self.record = record; self.until = until }
}

extension NativeAnalysisHistoryStore {
    public func trash(runID: EntityID<AnalysisRun>, until: Date) async throws {
        throw DomainValidationError.invalidState("history trash")
    }
    public func restore(runID: EntityID<AnalysisRun>, at instant: Date) async throws {
        throw DomainValidationError.invalidState("history trash")
    }
    public func trashed(
        spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID, at instant: Date
    ) async throws -> [NativeTrashedAnalysisRun] { [] }
}

public enum NativeAnalysisFreshness: Hashable, Sendable {
    case current, changedSource(currentGeneration: Revision)
}

public enum NativeAnalysisDelivery: Hashable, Sendable {
    case saved(NativeAnalysisRecord, NativeAnalysisFreshness)
    case historyUnsaved(NativeAnalysisRecord, NativeAnalysisFreshness)
    case withheld(EntityID<AnalysisRun>, NativeAnalysisFailure)
}

extension NativeAIReviewPolicy {
    public func completedRun(
        for period: NativeAIReviewPeriod, in history: [NativeAnalysisRecord]
    ) -> NativeAnalysisRecord? {
        history.first {
            $0.prepared.request.review == mark(period) && $0.state == .validated
                && $0.prepared.source.spaceID == spaceID
        }
    }
}
