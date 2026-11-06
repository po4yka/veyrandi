public import Foundation
public import VeyrandiCore

public enum NativeAnalysisLanguage: String, Hashable, Sendable { case english = "en_US", russian = "ru_RU" }
public enum NativeAnalysisQuestion: String, Hashable, Sendable { case overview, missingBalances, deficits, spending }
public enum NativeAnalysisFactKind: String, Hashable, Sendable {
    case balance, deficit, beforeOpening, missingOpening
    /// Spending of a category went up, went down, or stayed the same against the previous period.
    case increase, decrease, unchanged
}
public enum NativeAnalysisSection: String, Hashable, Sendable { case balances, needsReview, coverage, drivers, offsets }
public enum NativeAnalysisFailure: String, Error, Hashable, Sendable {
    case invalidScope, invalidConsent, staleReview, accessChanged, unsupportedLanguage
    case ineligible, disabled, resourcesNotReady, unknownUnavailable, capacityExceeded
    case invalidOutput, generationFailed, guardrail, refused, cancelled, alreadyInProgress, unknownOutcome
    /// Cloud route states. None of them switches to another route.
    case analysisOff, cloudNotConfigured, keyRejected, creditExhausted, rateLimited, timedOut, offline
    case modelUnavailable, providerFailed, routeChanged
    /// The model list is out of date and could not be read again, so the chosen model is not confirmed.
    case modelListOutdated
    /// The spending question needs accounts in one currency.
    case mixedCurrencies
    /// A reply holds an amount that the app did not calculate, so no sentence of it shows.
    case unverifiedAmount
    /// The scope, source or route of the thread changed, so the question starts a new thread.
    case threadChanged
}

public struct NativeAnalysisModelInfo: Hashable, Sendable {
    public static let onDeviceModelID = "apple.system.on-device"
    public static let onDeviceServiceID = "apple.on-device"
    public let modelID: String
    public let contextSize: Int
    public let runtime: String
    /// The cloud provider that runs the model, or nil for the on-device model.
    public let provider: NativeAIProvider?
    /// The reference of the stored key of a cloud route, never the key.
    public let keyHandle: UUID?
    public let keyOrigin: NativeAIKeyOrigin?
    public init(
        modelID: String = NativeAnalysisModelInfo.onDeviceModelID, contextSize: Int, runtime: String,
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
    public let question: NativeAnalysisQuestion
    /// The period and the conversion of the spending question; nil for the balance questions.
    public let spending: NativeSpendingRequest?
    /// The free question of a conversation turn; nil for the fixed questions.
    public let conversation: NativeConversationRequest?
    public init(
        run: AnalysisRun, authorization: RunAuthorizationRecords, selectedUnits: Set<EntityID<AccountUnit>>,
        cutoff: FinancialDate, language: NativeAnalysisLanguage = .english,
        question: NativeAnalysisQuestion = .overview,
        spending: NativeSpendingRequest? = nil, conversation: NativeConversationRequest? = nil
    ) {
        self.conversation = conversation
        self.run = run; self.authorization = authorization; self.selectedUnits = selectedUnits
        self.cutoff = cutoff; self.language = language; self.question = question
        self.spending = question == .spending ? spending ?? .init() : nil
    }
}

public struct NativeAnalysisFact: Hashable, Sendable {
    public let unit: AccountUnit
    public let accountName: String
    public let balance: BalanceBasis
    public let deficit: Money?
    public let snapshotID: EntityID<CalculationSnapshot>
    public var id: String { unit.id.rawValue.uuidString }
    public var kind: NativeAnalysisFactKind {
        switch balance {
        case .anchored: deficit?.amount.isPositive == true ? .deficit : .balance
        case .unknownBeforeOpening: .beforeOpening
        case .unavailableOpening: .missingOpening
        }
    }
    public init(
        unit: AccountUnit, accountName: String, balance: BalanceBasis, deficit: Money?,
        snapshotID: EntityID<CalculationSnapshot> = .init()
    ) {
        self.unit = unit; self.accountName = accountName; self.balance = balance
        self.deficit = deficit; self.snapshotID = snapshotID
    }
}

/// The model sees only stable identities and Core-derived kinds, never names, notes, money or raw ledger rows.
public struct NativeAnalysisFactDescriptor: Hashable, Sendable {
    public let id: String
    public let kind: NativeAnalysisFactKind
    /// The order of a spending fact by the size of its change, 1 for the largest. It is not an amount.
    public let rank: Int?
    public init(id: String, kind: NativeAnalysisFactKind, rank: Int? = nil) {
        self.id = id; self.kind = kind; self.rank = rank
    }
}

public struct NativeAnalysisModelInput: Hashable, Sendable {
    public let facts: [NativeAnalysisFactDescriptor]
    public let language: NativeAnalysisLanguage
    public let question: NativeAnalysisQuestion
    /// The reviewed route. A model that now runs on another route refuses the input.
    public let modelID: String
    public let provider: NativeAIProvider?
    public init(
        facts: [NativeAnalysisFactDescriptor], language: NativeAnalysisLanguage, question: NativeAnalysisQuestion,
        modelID: String = NativeAnalysisModelInfo.onDeviceModelID, provider: NativeAIProvider? = nil
    ) {
        self.facts = facts; self.language = language; self.question = question
        self.modelID = modelID; self.provider = provider
    }
}

/// One fact of the model prompt. The rank orders spending facts by the size of their change; balance facts have
/// none.
private struct NativeAnalysisPromptFact: Encodable { let id: String; let kind: String; let rank: Int? }

extension NativeAnalysisModelInput {
    private struct Prompt: Encodable {
        let question: String
        let facts: [NativeAnalysisPromptFact]
    }

    /// The JSON text that every model receives: the question and each fact's identifier, kind, and rank.
    public func prompt() throws -> Data {
        try JSONEncoder().encode(
            Prompt(
                question: question.rawValue,
                facts: facts.map { .init(id: $0.id, kind: $0.kind.rawValue, rank: $0.rank) }))
    }
}

public struct NativeAnalysisBlock: Hashable, Sendable {
    public let section: NativeAnalysisSection
    public let factIDs: [String]
    public init(section: NativeAnalysisSection, factIDs: [String]) { self.section = section; self.factIDs = factIDs }
}

public struct NativeAnalysisSelection: Hashable, Sendable {
    public let blocks: [NativeAnalysisBlock]
    /// The usage that a cloud provider reported. The on-device model reports none.
    public let usage: NativeAIUsage?
    /// The reply of a conversation turn, exactly as the model wrote it; nil for the fixed questions.
    public let reply: NativeConversationReply?
    public init(blocks: [NativeAnalysisBlock], usage: NativeAIUsage? = nil, reply: NativeConversationReply? = nil) {
        self.blocks = blocks; self.usage = usage; self.reply = reply
    }
}

public protocol NativeAnalysisModel: Sendable {
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness
    func generate(_ input: NativeAnalysisModelInput) async throws -> NativeAnalysisSelection
    /// One conversation turn. The model gets data only and no write seam; its reply is checked before it shows.
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection
    /// The dated prices of a cloud model, for the estimate before a request; nil when none are known.
    func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing?
}

extension NativeAnalysisModel {
    /// The on-device model has no price.
    public func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing? { nil }
    public func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        throw NativeAnalysisFailure.unknownUnavailable
    }
}

public struct NativeAnalysisPrepared: Hashable, Sendable {
    public let request: NativeAccountAnalysisRequest
    public let source: CalculationReadBasis
    public let facts: [NativeAnalysisFact]
    public let capturedAt: Date
    public let manifestID: EntityID<ContextManifest>
    public let model: NativeAnalysisModelInfo
    /// The exact aggregate of the spending question, and nil for the balance questions.
    public let spending: NativeSpendingFacts?
    /// What a conversation turn sends besides the facts; nil for the fixed questions.
    public let conversation: NativeConversationContext?
    /// The spending question sends only its category facts; the balance questions send the account facts.
    public var modelInput: NativeAnalysisModelInput {
        .init(
            facts: spending?.descriptors ?? facts.map { .init(id: $0.id, kind: $0.kind) },
            language: request.language, question: request.question, modelID: model.modelID,
            provider: model.provider)
    }
    public init(
        request: NativeAccountAnalysisRequest, source: CalculationReadBasis, facts: [NativeAnalysisFact],
        capturedAt: Date, manifestID: EntityID<ContextManifest> = .init(), model: NativeAnalysisModelInfo,
        spending: NativeSpendingFacts? = nil, conversation: NativeConversationContext? = nil
    ) {
        self.conversation = conversation
        self.request = request; self.source = source; self.facts = facts
        self.capturedAt = capturedAt; self.manifestID = manifestID; self.model = model; self.spending = spending
    }
}

public struct NativeAnalysisRecord: Hashable, Sendable {
    public let prepared: NativeAnalysisPrepared
    public let state: AnalysisRunState
    public let selection: NativeAnalysisSelection?
    public let failure: NativeAnalysisFailure?
    public let revision: Revision
    public init(
        prepared: NativeAnalysisPrepared, state: AnalysisRunState, selection: NativeAnalysisSelection? = nil,
        failure: NativeAnalysisFailure? = nil, revision: Revision = .initial
    ) {
        self.prepared = prepared; self.state = state; self.selection = selection
        self.failure = failure; self.revision = revision
    }
}

public protocol NativeAnalysisHistoryStore: Sendable {
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) async throws
        -> [NativeAnalysisRecord]
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) async throws -> NativeAnalysisRecord
}

public enum NativeAnalysisFreshness: Hashable, Sendable {
    case current, changedSource(currentGeneration: Revision)
}

public enum NativeAnalysisDelivery: Hashable, Sendable {
    case saved(NativeAnalysisRecord, NativeAnalysisFreshness)
    case historyUnsaved(NativeAnalysisRecord, NativeAnalysisFreshness)
    case withheld(EntityID<AnalysisRun>, NativeAnalysisFailure)
}
