public import Foundation

public enum CategoryApplicability: String, Hashable, Sendable {
    case expense, income, both

    /// Expense, fee, refund and outgoing interest components take expense categories; income and incoming
    /// interest components take income categories. `both` accepts either side. Every other purpose takes no category.
    public func permits(_ purpose: ComponentPurpose, direction: TransferDirection) -> Bool {
        let side: Self
        switch purpose {
        case .expense, .fee, .refund: side = .expense
        case .income: side = .income
        case .interest: side = direction == .incoming ? .income : .expense
        default: return false
        }
        return self == .both || self == side
    }
}

/// The Lucide icon of a category (DESIGN.md section 2). The raw value is the asset name, and `tag` is the icon of a
/// category that has no choice. Uncategorized has no category, so its dashed icon is not a case here.
public enum CategoryIcon: String, Hashable, Sendable, CaseIterable {
    case tag, house, shoppingBasket = "shopping-basket", utensils, bus, calendarSync = "calendar-sync"
    case heartPulse = "heart-pulse", receiptText = "receipt-text", plane
}

/// The identity color of a category, from the category color set of DESIGN.md section 9, in table order. A person
/// chooses one of these only; Uncategorized has no category, so its grey is not a case here.
public enum CategoryColor: String, Hashable, Sendable, CaseIterable {
    case housing, eating, fees, groceries, transport, travel, subscriptions, health

    /// The color of a new category: the first color in table order that no category uses, else the color that the
    /// fewest categories use, first in table order on a tie.
    public static func next(after used: some Sequence<Self>) -> Self {
        var counts = Dictionary(uniqueKeysWithValues: allCases.map { ($0, 0) })
        for color in used { counts[color, default: 0] += 1 }
        return allCases.min { counts[$0, default: 0] < counts[$1, default: 0] } ?? .housing
    }
}

extension LedgerCatalog {
    /// The color of the next new category of this space; removed categories do not hold a color.
    public var nextCategoryColor: CategoryColor {
        CategoryColor.next(after: categories.filter(\.metadata.state.isActive).map(\.color))
    }
}

public struct Category: Hashable, DomainEntity {
    public static let stableTag = "Category"
    public let id: EntityID<Category>
    public let metadata: RecordMetadata
    public let name: String
    public let parent: ScopedReference<Category>?
    public let applicability: CategoryApplicability
    public let icon: CategoryIcon
    public let color: CategoryColor

    public init(
        id: EntityID<Category> = .init(), metadata: RecordMetadata, name: String,
        parent: ScopedReference<Category>? = nil, applicability: CategoryApplicability = .expense,
        icon: CategoryIcon = .tag, color: CategoryColor
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("category name")
        }
        try parent?.require(spaceID: metadata.spaceID)
        guard parent?.id != id else { throw DomainValidationError.invalidValue("category cycle") }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.parent = parent
        self.applicability = applicability
        self.icon = icon
        self.color = color
    }

    public static func validateHierarchy(_ categories: [Self]) throws {
        guard Set(categories.map(\.id)).count == categories.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let lookup = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        for category in categories {
            var visited = Set<EntityID<Category>>()
            var current: Category? = category
            while let node = current {
                guard visited.insert(node.id).inserted else {
                    throw DomainValidationError.invalidValue("category cycle")
                }
                if let parent = node.parent {
                    guard let target = lookup[parent.id] else {
                        throw DomainValidationError.missingReference("category parent")
                    }
                    try target.metadata.require(spaceID: node.metadata.spaceID)
                    if node.metadata.state.hasFinancialEffect, !target.metadata.state.hasFinancialEffect {
                        throw DomainValidationError.invalidState("removed category parent")
                    }
                    current = target
                } else {
                    current = nil
                }
            }
        }
    }
}

public struct Tag: Hashable, DomainEntity {
    public static let stableTag = "Tag"
    public let id: EntityID<Tag>
    public let metadata: RecordMetadata
    public let name: String
    public init(id: EntityID<Tag> = .init(), metadata: RecordMetadata, name: String) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("tag name")
        }
        self.id = id
        self.metadata = metadata
        self.name = name
    }
}

public enum CounterpartyRole: String, Hashable, Sendable, CaseIterable { case merchant, recipient, person, client }

public struct Counterparty: Hashable, DomainEntity {
    public static let stableTag = "Counterparty"
    public let id: EntityID<Counterparty>
    public let metadata: RecordMetadata
    public let name: String
    public let roles: Set<CounterpartyRole>
    public init(
        id: EntityID<Counterparty> = .init(), metadata: RecordMetadata,
        name: String, roles: Set<CounterpartyRole> = []
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("counterparty name")
        }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.roles = roles
    }
}

public struct CounterpartyAlias: Hashable, Sendable {
    public let counterparty: ScopedReference<Counterparty>
    public let name: String
    public let reviewedAt: Date
    public init(counterparty: ScopedReference<Counterparty>, name: String, reviewedAt: Date) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("counterparty alias")
        }
        guard reviewedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("review time")
        }
        self.counterparty = counterparty
        self.name = name
        self.reviewedAt = reviewedAt
    }
}

public struct ClassificationSplit: Hashable, DomainEntity {
    public static let stableTag = "ClassificationSplit"
    public let id: EntityID<ClassificationSplit>
    public let metadata: RecordMetadata
    public let component: ScopedReference<EventComponent>
    public let amount: Money
    public let category: ScopedReference<Category>?
    /// What this part was for, when the person wrote it. The record note stays on the event.
    public let note: String?

    public init(
        id: EntityID<ClassificationSplit> = .init(), metadata: RecordMetadata,
        component: ScopedReference<EventComponent>, amount: Money, category: ScopedReference<Category>? = nil,
        note: String? = nil
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        try category?.require(spaceID: metadata.spaceID)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        self.id = id
        self.metadata = metadata
        self.component = component
        self.amount = amount
        self.category = category
        self.note = note
    }

    public static func validateTotal(_ splits: [Self], component: EventComponent) throws {
        var total = Money(.zero, currency: component.amount.currency)
        for split in splits {
            try split.metadata.require(spaceID: component.metadata.spaceID)
            guard split.component.id == component.id else {
                throw DomainValidationError.missingReference("classification component")
            }
            total = try total.adding(split.amount)
        }
        guard total == component.amount else { throw DomainValidationError.invalidValue("classification total") }
    }
}

public enum ClassificationTarget: Hashable, Sendable {
    case event(ScopedReference<LedgerEvent>)
    case component(ScopedReference<EventComponent>)
    case split(ScopedReference<ClassificationSplit>)
    public var spaceID: SpaceID {
        switch self {
        case .event(let reference): reference.spaceID
        case .component(let reference): reference.spaceID
        case .split(let reference): reference.spaceID
        }
    }
}

public struct TagLink: Hashable, Sendable {
    public let target: ClassificationTarget
    public let tag: ScopedReference<Tag>
    public init(target: ClassificationTarget, tag: ScopedReference<Tag>) throws {
        try tag.require(spaceID: target.spaceID)
        self.target = target
        self.tag = tag
    }

    /// Checks that each tag is linked once per target and not again at a level below a target that already
    /// carries it (event, then component, then split).
    public static func validateUnique(_ links: [TagLink], events: [LedgerEvent]) throws {
        guard Set(links).count == links.count else { throw DomainValidationError.invalidValue("duplicate tag link") }
        var parentOfComponent: [EntityID<EventComponent>: ClassificationTarget] = [:]
        var parentOfSplit: [EntityID<ClassificationSplit>: ClassificationTarget] = [:]
        for event in events {
            let space = event.metadata.spaceID
            for component in event.components {
                parentOfComponent[component.id] = .event(.init(spaceID: space, id: event.id))
            }
            for split in event.content.classifications {
                parentOfSplit[split.id] = .component(split.component)
            }
        }
        let linked = Set(links.map { LinkKey(target: $0.target, tag: $0.tag) })
        for link in links {
            var parent = Self.parent(of: link.target, components: parentOfComponent, splits: parentOfSplit)
            while let ancestor = parent {
                if linked.contains(LinkKey(target: ancestor, tag: link.tag)) {
                    throw DomainValidationError.invalidValue("inherited tag link")
                }
                parent = Self.parent(of: ancestor, components: parentOfComponent, splits: parentOfSplit)
            }
        }
    }

    private struct LinkKey: Hashable {
        let target: ClassificationTarget
        let tag: ScopedReference<Tag>
    }

    private static func parent(
        of target: ClassificationTarget, components: [EntityID<EventComponent>: ClassificationTarget],
        splits: [EntityID<ClassificationSplit>: ClassificationTarget]
    ) -> ClassificationTarget? {
        switch target {
        case .event: nil
        case .component(let reference): components[reference.id]
        case .split(let reference): splits[reference.id]
        }
    }
}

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
    /// Lower rank wins, as for a budget rule `rank`. The funding `priority` orders the other way: higher first.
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

    /// Input contains rules already matched to the candidate. Archived and trashed rules are disabled.
    /// Lower rank wins. Actions of equal rank merge: tags are united, exclusion is on when any action
    /// is on, and categories and account units must agree or be absent, otherwise the result is a conflict.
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
