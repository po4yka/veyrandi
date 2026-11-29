import Foundation

public enum RuleCondition: Hashable, Sendable {
    case account(ScopedReference<Account>)
    case currency(Currency)
    case counterparty(ScopedReference<Counterparty>)
    case purpose(ComponentPurpose)
    case textContains(String)
}

public struct RuleAction: Hashable, Sendable {
    public let category: ScopedReference<Category>?
    public let tags: Set<ScopedReference<Tag>>
    public let excludedFromReports: Bool
    public let accountUnit: ScopedReference<AccountUnit>?
    public init(
        category: ScopedReference<Category>? = nil, tags: Set<ScopedReference<Tag>> = [],
        excludedFromReports: Bool = false, accountUnit: ScopedReference<AccountUnit>? = nil
    ) {
        self.category = category
        self.tags = tags
        self.excludedFromReports = excludedFromReports
        self.accountUnit = accountUnit
    }

    public func require(spaceID: SpaceID) throws {
        try category?.require(spaceID: spaceID)
        try accountUnit?.require(spaceID: spaceID)
        for tag in tags { try tag.require(spaceID: spaceID) }
    }

    fileprivate func merging(_ other: Self) throws -> Self {
        if let category, let next = other.category, category != next { throw DomainValidationError.conflict }
        if let accountUnit, let next = other.accountUnit, accountUnit != next { throw DomainValidationError.conflict }
        return .init(
            category: category ?? other.category, tags: tags.union(other.tags),
            excludedFromReports: excludedFromReports || other.excludedFromReports,
            accountUnit: accountUnit ?? other.accountUnit)
    }
}

public struct ClassificationRule: Hashable, DomainEntity {
    public static let stableTag = "ClassificationRule"
    public let id: EntityID<ClassificationRule>
    public let metadata: RecordMetadata
    public let rank: Int
    public let conditions: [RuleCondition]
    public let action: RuleAction

    public init(
        id: EntityID<ClassificationRule> = .init(), metadata: RecordMetadata,
        rank: Int, conditions: [RuleCondition], action: RuleAction
    ) throws {
        try action.require(spaceID: metadata.spaceID)
        for condition in conditions {
            switch condition {
            case .account(let reference): try reference.require(spaceID: metadata.spaceID)
            case .counterparty(let reference): try reference.require(spaceID: metadata.spaceID)
            case .textContains(let text):
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw DomainValidationError.invalidValue("rule text condition")
                }
            default: break
            }
        }
        self.id = id
        self.metadata = metadata
        self.rank = rank
        self.conditions = conditions
        self.action = action
    }

    public static func resolveMatched(_ rules: [Self]) throws -> RuleAction? {
        guard Set(rules.map(\.metadata.spaceID)).count <= 1 else {
            throw DomainValidationError.scopeMismatch
        }
        let effective = rules.filter { $0.metadata.state.isActive }
        guard let best = effective.map(\.rank).min() else { return nil }
        var action = RuleAction()
        for rule in effective where rule.rank == best {
            action = try action.merging(rule.action)
        }
        return action
    }
}

public struct EntryTemplate: Hashable, DomainEntity {
    public static let stableTag = "EntryTemplate"
    public let id: EntityID<EntryTemplate>
    public let metadata: RecordMetadata
    public let name: String
    public let currency: Currency
    public let candidate: DraftCandidate
    public let details: DraftReviewDetails
    public init(
        id: EntityID<EntryTemplate> = .init(), metadata: RecordMetadata,
        name: String, currency: Currency, candidate: DraftCandidate, details: DraftReviewDetails = .init()
    ) throws {
        if let amount = candidate.amount, amount.currency != currency { throw DomainValidationError.currencyMismatch }
        try candidate.accountUnit?.require(spaceID: metadata.spaceID)
        try candidate.category?.require(spaceID: metadata.spaceID)
        try details.associations.require(spaceID: metadata.spaceID)
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("template name")
        }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.currency = currency
        self.candidate = candidate
        self.details = details
    }
}
