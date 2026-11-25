public import Foundation
public import VeyrandiCore

public struct NativeShoppingItem: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var quantity: ExactDecimal
    public var unit: String
    public var unitPrice: Money?
    public var discount: Money?
    public var taxPercent: ExactDecimal?
    public var inBasket: Bool
    public var category: EntityID<VeyrandiCore.Category>?

    public init(
        id: UUID = UUID(), name: String, quantity: ExactDecimal = .one, unit: String = "pieces",
        unitPrice: Money? = nil, discount: Money? = nil, taxPercent: ExactDecimal? = nil, inBasket: Bool = false,
        category: EntityID<VeyrandiCore.Category>? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.unitPrice = unitPrice
        self.discount = discount
        self.taxPercent = taxPercent
        self.inBasket = inBasket
        self.category = category
    }
}

public struct NativeShoppingCheckout: Hashable, Sendable, Identifiable {
    public enum State: Hashable, Sendable {
        case pending
        case recorded
        case reversed(reason: String, at: Date)  // swiftlint:disable:this identifier_name
    }

    public let id: UUID
    public let operationID: UUID
    public let eventID: EntityID<LedgerEvent>
    public var amount: Money
    public var unit: EntityID<AccountUnit>
    public var date: FinancialDate
    public var estimate: Money?
    public var state: State
    public let createdAt: Date

    public init(
        id: UUID = UUID(), operationID: UUID = UUID(), eventID: EntityID<LedgerEvent> = .init(), amount: Money,
        unit: EntityID<AccountUnit>, date: FinancialDate, estimate: Money? = nil, state: State = .pending,
        createdAt: Date
    ) {
        self.id = id
        self.operationID = operationID
        self.eventID = eventID
        self.amount = amount
        self.unit = unit
        self.date = date
        self.estimate = estimate
        self.state = state
        self.createdAt = createdAt
    }
}

public struct NativeShoppingList: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var note: String?
    public var currency: Currency
    public var items: [NativeShoppingItem]
    public var pendingCheckout: NativeShoppingCheckout?
    public var checkouts: [NativeShoppingCheckout]
    public var archived: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(), name: String, note: String? = nil, currency: Currency, items: [NativeShoppingItem] = [],
        pendingCheckout: NativeShoppingCheckout? = nil, checkouts: [NativeShoppingCheckout] = [],
        archived: Bool = false, createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.note = note
        self.currency = currency
        self.items = items
        self.pendingCheckout = pendingCheckout
        self.checkouts = checkouts
        self.archived = archived
        self.createdAt = createdAt
    }

    public var recordedCheckout: NativeShoppingCheckout? { checkouts.last { $0.state == .recorded } }
}

public struct NativeWeekendWindow: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var dates: FinancialDateRange
    public var budget: Money?
    public var category: EntityID<VeyrandiCore.Category>?
    public var goal: EntityID<SavingsGoal>?
    public var habit: EntityID<HabitRule>?
    public var archived: Bool

    public init(
        id: UUID = UUID(), name: String, dates: FinancialDateRange, budget: Money? = nil,
        category: EntityID<VeyrandiCore.Category>? = nil, goal: EntityID<SavingsGoal>? = nil,
        habit: EntityID<HabitRule>? = nil, archived: Bool = false
    ) {
        self.id = id
        self.name = name
        self.dates = dates
        self.budget = budget
        self.category = category
        self.goal = goal
        self.habit = habit
        self.archived = archived
    }
}

public enum NativePlanStatus: String, Hashable, Sendable, CaseIterable {
    case draft, active, onHold, completed, cancelled
}

public enum NativeWishlistState: Hashable, Sendable {
    case wanted
    case postponed
    case removed
    case bought(event: EntityID<LedgerEvent>)
}

public struct NativePlan: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var kind: PlanKind
    public var status: NativePlanStatus
    public var archived: Bool
    public var targetDate: FinancialDate?
    public var estimate: Money?
    public var category: EntityID<VeyrandiCore.Category>?
    public var note: String?
    public var wishlist: NativeWishlistState?
    public var costs: [NativePlanCost]
    public var stages: [NativePlanStage]
    public var options: [NativePlanOption]
    public var selectedOption: EntityID<PlanVariant>?
    public var horizonMonths: Int
    public var payments: [NativePlanPayment]
    public var fundingTarget: EntityID<FundingTarget>
    public var history: [NativePlanLifecycleEntry]
    public var fulfilledCosts: Set<EntityID<CostComponent>>
    public var waivedStages: Set<EntityID<PaymentStage>>
    public var scenarios: [NativePlanScenario]
    public var quote: NativePlanQuote
    public var revisions: [NativePlanEstimateRevision]
    public var priority: NativePlanPriority
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(), name: String, kind: PlanKind, status: NativePlanStatus = .draft, archived: Bool = false,
        targetDate: FinancialDate? = nil, estimate: Money? = nil, category: EntityID<VeyrandiCore.Category>? = nil,
        note: String? = nil, wishlist: NativeWishlistState? = nil, costs: [NativePlanCost] = [],
        stages: [NativePlanStage] = [], options: [NativePlanOption] = [], selectedOption: EntityID<PlanVariant>? = nil,
        horizonMonths: Int = 12, payments: [NativePlanPayment] = [], fundingTarget: EntityID<FundingTarget> = .init(),
        history: [NativePlanLifecycleEntry] = [], fulfilledCosts: Set<EntityID<CostComponent>> = [],
        waivedStages: Set<EntityID<PaymentStage>> = [], scenarios: [NativePlanScenario] = [],
        quote: NativePlanQuote = .init(), revisions: [NativePlanEstimateRevision] = [],
        priority: NativePlanPriority = .normal, createdAt: Date, updatedAt: Date
    ) {
        self.quote = quote
        self.revisions = revisions
        self.priority = priority
        self.history = history
        self.fulfilledCosts = fulfilledCosts
        self.waivedStages = waivedStages
        self.scenarios = scenarios
        self.costs = costs
        self.stages = stages
        self.options = options
        self.selectedOption = selectedOption
        self.horizonMonths = horizonMonths
        self.payments = payments
        self.fundingTarget = fundingTarget
        self.id = id
        self.name = name
        self.kind = kind
        self.status = status
        self.archived = archived
        self.targetDate = targetDate
        self.estimate = estimate
        self.category = category
        self.note = note
        self.wishlist = wishlist
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct NativeLifeBook: Hashable, Sendable {
    public var shoppingLists: [NativeShoppingList]
    public var weekendWindows: [NativeWeekendWindow]
    public var plans: [NativePlan]
    public var planTemplates: [NativePlanTemplate]
    public var jobs: [NativeJob]
    public var habits: [NativeHabit]
    public var ownedItems: [NativeOwnedItem]
    public var revision: Int

    public static let empty = Self()

    public init(
        shoppingLists: [NativeShoppingList] = [], weekendWindows: [NativeWeekendWindow] = [],
        plans: [NativePlan] = [], planTemplates: [NativePlanTemplate] = [], jobs: [NativeJob] = [],
        habits: [NativeHabit] = [], ownedItems: [NativeOwnedItem] = [], revision: Int = 0
    ) {
        self.planTemplates = planTemplates
        self.shoppingLists = shoppingLists
        self.weekendWindows = weekendWindows
        self.plans = plans
        self.jobs = jobs
        self.habits = habits
        self.ownedItems = ownedItems
        self.revision = revision
    }

    public func with(revision: Int) -> Self {
        var copy = self
        copy.revision = revision
        return copy
    }

    public func validate() throws {
        guard revision >= 0 else { throw DomainValidationError.invalidValue("life book revision") }
        try NativeLifeRules.unique(shoppingLists.map(\.id))
        try NativeLifeRules.unique(weekendWindows.map(\.id))
        try NativeLifeRules.unique(plans.map(\.id))
        let checkouts = shoppingLists.flatMap { list in list.checkouts + (list.pendingCheckout.map { [$0] } ?? []) }
        try NativeLifeRules.unique(checkouts.map(\.id))
        try NativeLifeRules.unique(checkouts.map(\.operationID))
        try NativeLifeRules.unique(checkouts.map(\.eventID))
        for list in shoppingLists { try NativeLifeRules.validate(list) }
        let habitIDs = Set(habits.map(\.id))
        for window in weekendWindows {
            try NativeLifeRules.name(window.name)
            try window.budget.map(NativeLifeRules.notNegative)
            if let habit = window.habit, !habitIDs.contains(habit) {
                throw DomainValidationError.missingReference("weekend habit")
            }
        }
        for plan in plans { try NativeLifeRules.validate(plan) }
        try NativeLifeRules.unique(planTemplates.map(\.id))
        try NativeLifeRules.unique(planTemplates.map { $0.name.lowercased() })
        for template in planTemplates {
            try NativeLifeRules.validate(
                NativePlan(
                    name: template.name, kind: template.kind, estimate: template.estimate, category: template.category,
                    note: template.note, costs: template.costs, priority: template.priority, createdAt: .distantPast,
                    updatedAt: .distantPast))
        }
        try NativeLifeRules.unique(jobs.map(\.id))
        try NativeLifeRules.unique(habits.map(\.id))
        try NativeLifeRules.unique(ownedItems.map(\.id))
        for job in jobs { try NativeLifeRules.validate(job) }
        for habit in habits { try NativeLifeRules.validate(habit) }
        for item in ownedItems { try NativeLifeRules.validate(item) }
    }
}

public protocol NativeLifeBookStore: Sendable {
    func read() async throws -> NativeLifeBook
    func save(_ book: NativeLifeBook, expectedRevision: Int) async throws -> NativeLifeBook
}

enum NativeLifeRules {
    static func unique<ID: Hashable>(_ ids: [ID]) throws {
        guard Set(ids).count == ids.count else { throw DomainValidationError.duplicateIdentity }
    }

    static func name(_ text: String) throws {
        guard DomainText.label(text, maximumLength: 80) == text else {
            throw DomainValidationError.invalidValue("life name")
        }
    }

    static func text(_ text: String?, maximumLength: Int) throws {
        guard let text else { return }
        guard text.count <= maximumLength else { throw DomainValidationError.invalidValue("life text") }
    }

    static func notNegative(_ money: Money) throws {
        guard !money.isNegative else { throw DomainValidationError.invalidValue("negative life amount") }
    }

    static func validate(_ list: NativeShoppingList) throws {
        try name(list.name)
        try text(list.note, maximumLength: 1000)
        try unique(list.items.map(\.id))
        for item in list.items { try validate(item, currency: list.currency) }
        if let pending = list.pendingCheckout {
            guard pending.state == .pending, list.recordedCheckout == nil else {
                throw DomainValidationError.invalidState("pending shopping checkout")
            }
            try validate(pending, currency: list.currency)
        }
        for checkout in list.checkouts {
            guard checkout.state != .pending else { throw DomainValidationError.invalidState("shopping checkout") }
            try validate(checkout, currency: list.currency)
        }
        guard list.checkouts.filter({ $0.state == .recorded }).count <= 1 else {
            throw DomainValidationError.invalidState("recorded shopping checkouts")
        }
    }

    static func validate(_ item: NativeShoppingItem, currency: Currency) throws {
        try name(item.name)
        guard DomainText.label(item.unit, maximumLength: 40) == item.unit, item.quantity.isPositive,
            item.taxPercent.map({ !$0.isNegative && $0 <= ExactDecimal(integer: 100) }) ?? true
        else { throw DomainValidationError.invalidValue("shopping item") }
        if let price = item.unitPrice {
            try price.require(currency: currency)
            try notNegative(price)
        }
        if let discount = item.discount {
            try discount.require(currency: currency)
            try notNegative(discount)
            if let price = item.unitPrice, discount.amount > (try price.multiplied(by: item.quantity)).amount {
                throw DomainValidationError.invalidValue("shopping discount")
            }
        }
    }

    static func validate(_ checkout: NativeShoppingCheckout, currency: Currency) throws {
        try checkout.amount.requirePositive()
        try checkout.amount.requireEntryPrecision()
        if let estimate = checkout.estimate {
            try estimate.require(currency: currency)
            try notNegative(estimate)
        }
        if case .reversed(let reason, _) = checkout.state {
            guard DomainText.label(reason, maximumLength: 200) != nil else {
                throw DomainValidationError.invalidValue("checkout correction reason")
            }
        }
    }

    static func validate(_ plan: NativePlan) throws {
        try name(plan.name)
        try text(plan.note, maximumLength: 1000)
        try plan.estimate.map(notNegative)
        try validateStructure(plan)
        guard plan.wishlist == nil || plan.kind == .purchase, plan.updatedAt >= plan.createdAt else {
            throw DomainValidationError.invalidState("plan")
        }
    }
}
