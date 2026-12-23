public import Foundation

public struct DraftCandidate: Hashable, Sendable {
    public let purpose: ComponentPurpose?
    public let accountUnit: ScopedReference<AccountUnit>?
    public let amount: Money?
    public let dates: DateRoles?
    public let category: ScopedReference<Category>?
    public init(
        purpose: ComponentPurpose? = nil, accountUnit: ScopedReference<AccountUnit>? = nil,
        amount: Money? = nil, dates: DateRoles? = nil, category: ScopedReference<Category>? = nil
    ) {
        self.purpose = purpose
        self.accountUnit = accountUnit
        self.amount = amount
        self.dates = dates
        self.category = category
    }
}

public struct DraftValidationIssue: Hashable, Sendable {
    public let field: String
    public let code: String
    public init(field: String, code: String) {
        self.field = field
        self.code = code
    }
}

public enum DraftState: Hashable, Sendable {
    case editing
    case readyForReview
    case accepted(ScopedReference<CommandReceipt>)
    case invalid([DraftValidationIssue])
}

public struct Draft: Hashable, DomainEntity {
    public static let stableTag = "Draft"
    public let id: EntityID<Draft>
    public let metadata: RecordMetadata
    public let candidate: DraftCandidate
    public let review: DraftReview
    public var source: ScopedReference<SourceEvidence>? { review.source }
    public var state: DraftState { review.state }
    public init(
        id: EntityID<Draft> = .init(), metadata: RecordMetadata, candidate: DraftCandidate,
        review: DraftReview = .init()
    ) throws {
        try candidate.accountUnit?.require(spaceID: metadata.spaceID)
        try candidate.category?.require(spaceID: metadata.spaceID)
        try review.source?.require(spaceID: metadata.spaceID)
        try review.details.associations.require(spaceID: metadata.spaceID)
        if case .accepted(let command) = review.state { try command.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.candidate = candidate
        self.review = review
        switch review.state {
        case .readyForReview, .accepted: try requireComplete()
        case .invalid(let issues) where issues.isEmpty: throw DomainValidationError.invalidValue("draft issues")
        default: break
        }
    }

    private static let draftablePurposes: Set<ComponentPurpose> = [
        .expense, .fee, .depositExposure, .retainedDeposit, .income, .refund, .depositReturn,
    ]

    public func requireComplete() throws {
        guard let purpose = candidate.purpose, candidate.accountUnit != nil, candidate.dates != nil,
            let amount = candidate.amount
        else { throw DomainValidationError.invalidValue("incomplete draft") }
        guard Self.draftablePurposes.contains(purpose) else {
            throw DomainValidationError.invalidValue("draft purpose")
        }
        try amount.requirePositive()
        try amount.requireEntryPrecision()
    }
}

public enum ImportField: String, Hashable, Sendable, CaseIterable {
    case date, amount, currency, account, category, counterparty, note, tags
}

public struct ImportMapping: Hashable, Sendable {
    public let dateFormat: String
    public let decimalSeparator: String
    public let expenseSign: ImportExpenseSign
    public let fieldColumns: [ImportField: String]
    public static let dateFormats: [String] = [
        "yyyy-MM-dd", "dd.MM.yyyy", "dd/MM/yyyy", "MM/dd/yyyy", "yyyy/MM/dd", "yyyy.MM.dd", "yyyy-MM-dd HH:mm:ss",
        "yyyy/MM/dd HH:mm:ss", "dd.MM.yyyy HH:mm:ss", "yyyy年M月d日", "dd-MM-yyyy", "MM-dd-yyyy", "yyyyMMdd",
        "dd/MM/yyyy HH:mm:ss", "dd-MMM-yyyy", "dd/MM/yy",
    ]
    public init(
        dateFormat: String, decimalSeparator: String, expenseSign: ImportExpenseSign,
        fieldColumns: [ImportField: String]
    ) throws {
        let names = fieldColumns.mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard Self.dateFormats.contains(dateFormat), [".", ","].contains(decimalSeparator),
            names[.date] != nil, names[.amount] != nil,
            names.values.allSatisfy({ !$0.isEmpty }), Set(names.values).count == names.count
        else { throw DomainValidationError.invalidValue("import mapping") }
        self.dateFormat = dateFormat
        self.decimalSeparator = decimalSeparator
        self.expenseSign = expenseSign
        self.fieldColumns = names
    }
}

public enum ImportExpenseSign: String, Hashable, Sendable { case positive, negative }
public enum ImportCommitPolicy: Hashable, Sendable { case atomicSelection, disclosedChunks(maximumRows: Int) }
public enum ImportRowState: Hashable, Sendable {
    case ready, excluded, duplicate(ScopedReference<LedgerEvent>)
    case failed([DraftValidationIssue]), accepted(ScopedReference<CommandReceipt>)
}

public struct ImportRow: Hashable, DomainEntity {
    public static let stableTag = "ImportRow"
    public let id: EntityID<ImportRow>
    public let metadata: RecordMetadata
    public let stableSourceRowID: String
    public let candidate: DraftCandidate
    public let state: ImportRowState
    public init(
        id: EntityID<ImportRow> = .init(), metadata: RecordMetadata, stableSourceRowID: String,
        candidate: DraftCandidate, state: ImportRowState = .ready
    ) throws {
        guard !stableSourceRowID.isEmpty else { throw DomainValidationError.invalidValue("source row ID") }
        try candidate.accountUnit?.require(spaceID: metadata.spaceID)
        try candidate.category?.require(spaceID: metadata.spaceID)
        switch state {
        case .duplicate(let event): try event.require(spaceID: metadata.spaceID)
        case .accepted(let command): try command.require(spaceID: metadata.spaceID)
        default: break
        }
        self.id = id
        self.metadata = metadata
        self.stableSourceRowID = stableSourceRowID
        self.candidate = candidate
        self.state = state
    }
}

public struct ImportSourceIdentity: Hashable, Sendable {
    public let sourceName: String
    public let contentDigest: String
    public let evidence: ScopedReference<SourceEvidence>?
    public init(sourceName: String, contentDigest: String, evidence: ScopedReference<SourceEvidence>? = nil) throws {
        guard !sourceName.isEmpty, !contentDigest.isEmpty else {
            throw DomainValidationError.invalidValue("import source identity")
        }
        self.sourceName = sourceName
        self.contentDigest = contentDigest
        self.evidence = evidence
    }
}

public struct PriorImportAcceptance: Hashable, Sendable {
    public let contentDigest: String
    public let stableSourceRowID: String
    public let result: ScopedReference<CommandReceipt>
    public init(contentDigest: String, stableSourceRowID: String, result: ScopedReference<CommandReceipt>) throws {
        guard !contentDigest.isEmpty, !stableSourceRowID.isEmpty else {
            throw DomainValidationError.invalidValue("prior import acceptance")
        }
        self.contentDigest = contentDigest
        self.stableSourceRowID = stableSourceRowID
        self.result = result
    }
}

public struct ImportBatchConfiguration: Hashable, Sendable {
    public let source: ImportSourceIdentity
    public let mapping: ImportMapping
    public let policy: ImportCommitPolicy
    public init(source: ImportSourceIdentity, mapping: ImportMapping, policy: ImportCommitPolicy = .atomicSelection) {
        self.source = source
        self.mapping = mapping
        self.policy = policy
    }
}

public struct ImportBatch: Hashable, DomainEntity {
    public static let stableTag = "ImportBatch"
    public let id: EntityID<ImportBatch>
    public let metadata: RecordMetadata
    public let configuration: ImportBatchConfiguration
    public var mapping: ImportMapping { configuration.mapping }
    public var policy: ImportCommitPolicy { configuration.policy }
    public let rows: [ImportRow]
    public init(
        id: EntityID<ImportBatch> = .init(), metadata: RecordMetadata, configuration: ImportBatchConfiguration,
        rows: [ImportRow]
    ) throws {
        guard Set(rows.map(\.id)).count == rows.count,
            Set(rows.map(\.stableSourceRowID)).count == rows.count
        else { throw DomainValidationError.duplicateIdentity }
        for row in rows { try row.metadata.require(spaceID: metadata.spaceID) }
        try configuration.source.evidence?.require(spaceID: metadata.spaceID)
        if case .disclosedChunks(let limit) = configuration.policy, limit <= 0 {
            throw DomainValidationError.invalidValue("import chunk limit")
        }
        self.id = id
        self.metadata = metadata
        self.configuration = configuration
        self.rows = rows
    }

    public func priorResults(in prior: [PriorImportAcceptance]) throws -> [String: ScopedReference<CommandReceipt>] {
        let digest = configuration.source.contentDigest
        var results: [String: ScopedReference<CommandReceipt>] = [:]
        for acceptance in prior where acceptance.contentDigest == digest {
            try acceptance.result.require(spaceID: metadata.spaceID)
            results[acceptance.stableSourceRowID] = acceptance.result
        }
        return results.filter { key, _ in rows.contains { $0.stableSourceRowID == key } }
    }

    public func selectedRows(_ ids: Set<EntityID<ImportRow>>, prior: [PriorImportAcceptance]) throws -> [ImportRow] {
        let selected = rows.filter { ids.contains($0.id) }
        guard selected.count == ids.count else { throw DomainValidationError.missingReference("import row") }
        let accepted = try priorResults(in: prior)
        for row in selected {
            guard row.state == .ready, row.metadata.state.isActive, accepted[row.stableSourceRowID] == nil else {
                throw DomainValidationError.invalidState("import selection")
            }
            let draft = try Draft(metadata: row.metadata, candidate: row.candidate)
            try draft.requireComplete()
        }
        return selected
    }
}

public enum MatchOutcome: Hashable, Sendable { case matched(ScopedReference<LedgerEvent>), separate }

public struct MatchDecision: Hashable, Sendable {
    public let evidence: Set<ScopedReference<SourceEvidence>>
    public let outcome: MatchOutcome
    public let basis: String
    public let reviewedAt: Date
    public init(
        evidence: Set<ScopedReference<SourceEvidence>>, outcome: MatchOutcome, basis: String, reviewedAt: Date
    ) throws {
        guard !evidence.isEmpty, let spaceID = evidence.first?.spaceID else {
            throw DomainValidationError.invalidValue("match evidence")
        }
        try DomainValidation.name(basis)
        guard reviewedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("review time")
        }
        for item in evidence { try item.require(spaceID: spaceID) }
        if case .matched(let event) = outcome { try event.require(spaceID: spaceID) }
        self.evidence = evidence
        self.outcome = outcome
        self.basis = basis
        self.reviewedAt = reviewedAt
    }
}
