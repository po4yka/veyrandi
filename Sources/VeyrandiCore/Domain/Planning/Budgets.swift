public enum BudgetMode: String, Hashable, Sendable { case expenseLimit, cashAssignment }
public enum RolloverMode: String, Hashable, Sendable { case none, positiveOnly, signed }

public struct BudgetRollover: Hashable, Sendable {
    public let mode: RolloverMode
    public let cap: Money?
    public let revision: Revision

    public init(mode: RolloverMode = .none, cap: Money? = nil, revision: Revision = .initial) throws {
        if let cap { try PlanningValidation.nonnegative(cap) }
        self.mode = mode
        self.cap = cap
        self.revision = revision
    }
}

public struct BudgetDefinition: Hashable, Sendable {
    public let name: String
    public let mode: BudgetMode
    public let currency: Currency

    public init(name: String, mode: BudgetMode, currency: Currency) throws {
        try PlanningValidation.name(name)
        self.name = name
        self.mode = mode
        self.currency = currency
    }
}

public struct Budget: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Budget"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: BudgetDefinition

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: BudgetDefinition) {
        self.id = id
        self.metadata = metadata
        self.definition = definition
    }
}

public struct BudgetPeriodDefinition: Hashable, Sendable {
    public let dates: FinancialDateRange
    public let limit: Money?
    public let rollover: BudgetRollover
    public let closedSnapshot: ScopedReference<CalculationSnapshot>?

    public init(
        dates: FinancialDateRange, limit: Money? = nil,
        rollover: BudgetRollover, closedSnapshot: ScopedReference<CalculationSnapshot>? = nil
    ) throws {
        if let limit { try PlanningValidation.nonnegative(limit) }
        self.dates = dates
        self.limit = limit
        self.rollover = rollover
        self.closedSnapshot = closedSnapshot
    }
}

public struct BudgetPeriod: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BudgetPeriod"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let budget: ScopedReference<Budget>
    public let definition: BudgetPeriodDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata,
        budget: ScopedReference<Budget>, definition: BudgetPeriodDefinition
    ) throws {
        try budget.require(spaceID: metadata.spaceID)
        try definition.closedSnapshot?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.budget = budget
        self.definition = definition
    }
}

public struct BudgetSelection: Hashable, Sendable {
    public let categories: Set<ScopedReference<Category>>
    public let tags: Set<ScopedReference<Tag>>
    public let accounts: Set<ScopedReference<Account>>
    public let contexts: Set<ScopedReference<Context>>
    public let excluded: Bool

    public init(
        categories: Set<ScopedReference<Category>> = [], tags: Set<ScopedReference<Tag>> = [],
        accounts: Set<ScopedReference<Account>> = [], contexts: Set<ScopedReference<Context>> = [],
        excluded: Bool = false
    ) {
        self.categories = categories
        self.tags = tags
        self.accounts = accounts
        self.contexts = contexts
        self.excluded = excluded
    }

    func require(spaceID: SpaceID) throws {
        for item in categories { try item.require(spaceID: spaceID) }
        for item in tags { try item.require(spaceID: spaceID) }
        for item in accounts { try item.require(spaceID: spaceID) }
        for item in contexts { try item.require(spaceID: spaceID) }
    }
}

public struct BudgetRule: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BudgetRule"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let budget: ScopedReference<Budget>
    /// Lower rank wins, as in classification rules. Funding priority ranks the other way: higher is served first.
    public let rank: Int
    public let selection: BudgetSelection
    /// A rule with a limit is an envelope: the limit of one category inside an expense-limit budget.
    public let limit: Money?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, budget: ScopedReference<Budget>,
        rank: Int, selection: BudgetSelection, limit: Money? = nil
    ) throws {
        try budget.require(spaceID: metadata.spaceID)
        try selection.require(spaceID: metadata.spaceID)
        if let limit { try PlanningValidation.nonnegative(limit); try limit.requireEntryPrecision() }
        self.id = id
        self.metadata = metadata
        self.budget = budget
        self.rank = rank
        self.selection = selection
        self.limit = limit
    }

    var isEnvelope: Bool {
        limit != nil && selection.categories.count == 1 && selection.tags.isEmpty && selection.accounts.isEmpty
            && selection.contexts.isEmpty && !selection.excluded
    }
}

public struct SavingsGoal: DomainEntity, Hashable, Sendable {
    public static let stableTag = "SavingsGoal"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let target: ScopedReference<FundingTarget>
    public let account: ScopedReference<AccountUnit>?
    public let image: ScopedReference<Attachment>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, target: ScopedReference<FundingTarget>,
        account: ScopedReference<AccountUnit>? = nil, image: ScopedReference<Attachment>? = nil
    ) throws {
        try target.require(spaceID: metadata.spaceID)
        try account?.require(spaceID: metadata.spaceID)
        try image?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.target = target
        self.account = account
        self.image = image
    }
}
