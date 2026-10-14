public import Foundation
public import VeyrandiCore

public enum NativeAnalysisLanguage: String, Hashable, Sendable { case english = "en_US", russian = "ru_RU" }
public enum NativeAnalysisQuestion: String, Hashable, Sendable { case overview, missingBalances, deficits }
public enum NativeAnalysisFactKind: String, Hashable, Sendable { case balance, deficit, beforeOpening, missingOpening }
public enum NativeAnalysisSection: String, Hashable, Sendable { case balances, needsReview, coverage }
public enum NativeAnalysisFailure: String, Error, Hashable, Sendable {
    case invalidScope, invalidConsent, staleReview, accessChanged, unsupportedLanguage
    case ineligible, disabled, resourcesNotReady, unknownUnavailable, capacityExceeded
    case invalidOutput, generationFailed, guardrail, refused, cancelled, alreadyInProgress, unknownOutcome
}

public struct NativeAnalysisModelInfo: Hashable, Sendable {
    public static let onDeviceModelID = "apple.system.on-device"
    public let modelID: String
    public let contextSize: Int
    public let runtime: String
    public init(modelID: String = NativeAnalysisModelInfo.onDeviceModelID, contextSize: Int, runtime: String) {
        self.modelID = modelID; self.contextSize = contextSize; self.runtime = runtime
    }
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
    public init(
        run: AnalysisRun, authorization: RunAuthorizationRecords, selectedUnits: Set<EntityID<AccountUnit>>,
        cutoff: FinancialDate, language: NativeAnalysisLanguage = .english, question: NativeAnalysisQuestion = .overview
    ) {
        self.run = run; self.authorization = authorization; self.selectedUnits = selectedUnits
        self.cutoff = cutoff; self.language = language; self.question = question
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
    public init(id: String, kind: NativeAnalysisFactKind) { self.id = id; self.kind = kind }
}

public struct NativeAnalysisModelInput: Hashable, Sendable {
    public let facts: [NativeAnalysisFactDescriptor]
    public let language: NativeAnalysisLanguage
    public let question: NativeAnalysisQuestion
    public init(
        facts: [NativeAnalysisFactDescriptor], language: NativeAnalysisLanguage, question: NativeAnalysisQuestion
    ) {
        self.facts = facts; self.language = language; self.question = question
    }
}

public struct NativeAnalysisBlock: Hashable, Sendable {
    public let section: NativeAnalysisSection
    public let factIDs: [String]
    public init(section: NativeAnalysisSection, factIDs: [String]) { self.section = section; self.factIDs = factIDs }
}

public struct NativeAnalysisSelection: Hashable, Sendable {
    public let blocks: [NativeAnalysisBlock]
    public init(blocks: [NativeAnalysisBlock]) { self.blocks = blocks }
}

public protocol NativeAnalysisModel: Sendable {
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness
    func generate(_ input: NativeAnalysisModelInput) async throws -> NativeAnalysisSelection
}

public struct NativeAnalysisPrepared: Hashable, Sendable {
    public let request: NativeAccountAnalysisRequest
    public let source: CalculationReadBasis
    public let facts: [NativeAnalysisFact]
    public let capturedAt: Date
    public let manifestID: EntityID<ContextManifest>
    public let model: NativeAnalysisModelInfo
    public var modelInput: NativeAnalysisModelInput {
        .init(
            facts: facts.map { .init(id: $0.id, kind: $0.kind) }, language: request.language, question: request.question
        )
    }
    public init(
        request: NativeAccountAnalysisRequest, source: CalculationReadBasis, facts: [NativeAnalysisFact],
        capturedAt: Date, manifestID: EntityID<ContextManifest> = .init(), model: NativeAnalysisModelInfo
    ) {
        self.request = request; self.source = source; self.facts = facts
        self.capturedAt = capturedAt; self.manifestID = manifestID; self.model = model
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
