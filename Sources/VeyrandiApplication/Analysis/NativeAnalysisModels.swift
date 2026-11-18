public import Foundation
public import VeyrandiCore

public enum NativeAnalysisLanguage: String, Hashable, Sendable { case english = "en_US", russian = "ru_RU" }
public enum NativeAnalysisFailure: String, Error, Hashable, Sendable {
    case invalidScope, invalidConsent, staleReview, accessChanged, unsupportedLanguage
    case ineligible, disabled, resourcesNotReady, unknownUnavailable, capacityExceeded
    case invalidOutput, generationFailed, guardrail, refused, cancelled, alreadyInProgress, unknownOutcome
    /// Cloud route states. None of them switches to another route.
    case analysisOff, cloudNotConfigured, keyRejected, creditExhausted, rateLimited, timedOut, offline
    case modelUnavailable, providerFailed, routeChanged
    /// The provider answered with another model than the reviewed one. The answer is complete and paid for, and it
    /// does not show. `routeChanged` is found before a send, so nothing was sent then.
    case answeredByAnotherModel
    /// The model list is out of date and could not be read again, so the chosen model is not confirmed.
    case modelListOutdated
    /// The spending question needs accounts in one currency.
    case mixedCurrencies
    /// A reply holds an amount that the app did not calculate, so no sentence of it shows.
    case unverifiedAmount
    /// The scope, source or route of the thread changed, so the question starts a new thread.
    case threadChanged
    /// The person's monthly AI spending limit refused the send, or could not be checked. Nothing was sent.
    case overLimit, limitUnchecked
}

extension NativeAnalysisFailure {
    /// The request of a cloud run reached the provider or may have reached it, so a charge is possible. The record
    /// keeps the failure, so this is the one rule for "may still charge" on every screen.
    public var mayHaveCharge: Bool {
        [.timedOut, .providerFailed, .invalidOutput, .answeredByAnotherModel].contains(self)
    }
}

public struct NativeAnalysisModelInfo: Hashable, Sendable {
    public static let onDeviceModelID = "apple.system.on-device"
    public static let onDeviceServiceID = "apple.on-device"
    public let modelID: String
    /// The input limit in tokens; nil when the provider does not list it. Unknown is not small.
    public let contextSize: Int?
    public let runtime: String
    /// The cloud provider that runs the model, or nil for the on-device model.
    public let provider: NativeAIProvider?
    /// The reference of the stored key of a cloud route, never the key.
    public let keyHandle: UUID?
    public let keyOrigin: NativeAIKeyOrigin?
    public init(
        modelID: String = NativeAnalysisModelInfo.onDeviceModelID, contextSize: Int?, runtime: String,
        provider: NativeAIProvider? = nil, keyHandle: UUID? = nil, keyOrigin: NativeAIKeyOrigin? = nil
    ) {
        self.modelID = modelID; self.contextSize = contextSize; self.runtime = runtime; self.provider = provider
        self.keyHandle = keyHandle; self.keyOrigin = keyOrigin
    }

    /// The same model on the same provider with the same key. A request that was reviewed for another route needs a
    /// new review.
    public func sameRoute(as other: Self) -> Bool {
        modelID == other.modelID && provider == other.provider && keyHandle == other.keyHandle
    }
    public var serviceID: String { provider?.serviceID ?? Self.onDeviceServiceID }
    public var route: ServiceRoute { provider?.route ?? .local }
    /// Every service that receives the request. The on-device model has none.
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
    /// The period and the conversion of the spending facts.
    public let spending: NativeSpendingRequest
    /// The free question of the turn.
    public let conversation: NativeConversationRequest
    /// The periodic review and period that generated this run, if any.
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

    /// The run scope that a reviewed request must name: accounts at the cutoff, their activity, and the Data scope
    /// domains that the person turned on.
    public static func scope(spaceID: SpaceID, domains: Set<NativeConversationDomain> = []) throws -> AnalysisScope {
        try AnalysisScope(spaces: [spaceID], domains: Set(domains.map(\.financial)).union([.accounts, .activity]))
    }

    /// The Data scope domains of the run besides the records.
    public var domains: Set<NativeConversationDomain> {
        Set(NativeConversationDomain.allCases.filter { run.request.scope.domains.contains($0.financial) })
    }
}

/// A Data scope domain besides the records, which every run reads.
public enum NativeConversationDomain: String, CaseIterable, Hashable, Sendable {
    case budgets, subscriptions, planned

    public var financial: FinancialDomain {
        switch self {
        case .budgets: .budgets
        case .subscriptions: .subscriptions
        case .planned: .plans
        }
    }

    /// The value kinds that this domain adds to a run.
    public var kinds: Set<NativeConversationValueKind> {
        switch self {
        case .budgets: [.budgetLimit, .budgetSpent]
        case .subscriptions: [.subscriptionCharge]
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
    /// The reply of the turn, exactly as the model wrote it.
    public let reply: NativeConversationReply
    /// The usage that a cloud provider reported. The on-device model reports none.
    public let usage: NativeAIUsage?
    public init(reply: NativeConversationReply, usage: NativeAIUsage? = nil) {
        self.reply = reply; self.usage = usage
    }
}

public protocol NativeAnalysisModel: Sendable {
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness
    /// One conversation turn. The model gets data only and no write seam; its reply is checked before it shows.
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection
    /// The same turn, streamed: `partial` receives the complete sentences so far, as the model wrote them. They
    /// have no authority; only the returned reply is checked and kept.
    func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection
    /// The dated prices of a cloud model, for the estimate before a request; nil when none are known.
    func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing?
    /// The review switch of Settings: true opens the review before every cloud request.
    func reviewsBeforeSending() async -> Bool
}

extension NativeAnalysisModel {
    /// A model without a stream answers once.
    public func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection {
        try await converse(input)
    }

    /// The on-device model has no price.
    public func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing? { nil }

    /// A model without settings reviews every cloud request.
    public func reviewsBeforeSending() async -> Bool { true }
}

public struct NativeAnalysisPrepared: Hashable, Sendable {
    public let request: NativeAccountAnalysisRequest
    public let source: CalculationReadBasis
    public let facts: [NativeAnalysisFact]
    public let capturedAt: Date
    public let manifestID: EntityID<ContextManifest>
    public let model: NativeAnalysisModelInfo
    /// The exact aggregate of the spending of the selected accounts.
    public let spending: NativeSpendingFacts
    /// What the turn sends besides the facts.
    public let conversation: NativeConversationContext
    /// The upper estimate of the send in US dollars at the dated prices of the review. The run keeps it, so a
    /// later price change or a model that left the price table does not change what the turn shows. Nil on the
    /// device route and for a model without known prices.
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
    /// The usage of a reply that arrived and was then withheld: its values no longer matched the ledger, it held
    /// an amount that could not be checked, or the person stopped the run. The reply is not kept; what the
    /// provider reported for it is, so the turn can state the charge.
    public let withheldUsage: NativeAIUsage?
    public let revision: Revision
    public init(
        prepared: NativeAnalysisPrepared, state: AnalysisRunState, selection: NativeAnalysisSelection? = nil,
        failure: NativeAnalysisFailure? = nil, withheldUsage: NativeAIUsage? = nil, revision: Revision = .initial
    ) {
        self.prepared = prepared; self.state = state; self.selection = selection
        self.failure = failure; self.withheldUsage = withheldUsage; self.revision = revision
    }

    /// The usage that the provider reported for this run, for a shown reply or a withheld one.
    public var usage: NativeAIUsage? { selection?.usage ?? withheldUsage }
}

public protocol NativeAnalysisHistoryStore: Sendable {
    /// The runs that are not in Trash.
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) async throws
        -> [NativeAnalysisRecord]
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) async throws -> NativeAnalysisRecord
    /// Moves a run to Trash until `until`. It leaves the history and the threads; the provider's copy is separate.
    func trash(runID: EntityID<AnalysisRun>, until: Date) async throws
    /// Returns a run from Trash. A run whose Trash time ended is gone.
    func restore(runID: EntityID<AnalysisRun>, at instant: Date) async throws
    /// The runs in Trash at `instant`. Runs whose Trash time ended are deleted first.
    func trashed(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID, at instant: Date) async throws
        -> [NativeTrashedAnalysisRun]
}

/// A run in Trash and the last moment it can return.
public struct NativeTrashedAnalysisRun: Hashable, Sendable {
    public static let days = 30
    public let record: NativeAnalysisRecord
    public let until: Date
    public init(record: NativeAnalysisRecord, until: Date) { self.record = record; self.until = until }
}

extension NativeAnalysisHistoryStore {
    /// A store without Trash refuses every Trash action. The device store implements them.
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
