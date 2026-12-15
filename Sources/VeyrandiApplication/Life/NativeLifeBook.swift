public import Foundation
public import VeyrandiCore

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
        try NativeRecordChecks.unique(shoppingLists.map(\.id))
        try NativeRecordChecks.unique(weekendWindows.map(\.id))
        try NativeRecordChecks.unique(plans.map(\.id))
        let checkouts = shoppingLists.flatMap { list in list.checkouts + (list.pendingCheckout.map { [$0] } ?? []) }
        try NativeRecordChecks.unique(checkouts.map(\.id))
        try NativeRecordChecks.unique(checkouts.map(\.operationID))
        try NativeRecordChecks.unique(checkouts.map(\.eventID))
        for list in shoppingLists { try NativeLifeRules.validate(list) }
        let habitIDs = Set(habits.map(\.id))
        for window in weekendWindows {
            try NativeRecordChecks.name(window.name)
            try window.budget.map(NativeRecordChecks.notNegative)
            if let habit = window.habit, !habitIDs.contains(habit) {
                throw DomainValidationError.missingReference("weekend habit")
            }
        }
        for plan in plans { try NativePlanRules.validate(plan) }
        try NativeRecordChecks.unique(planTemplates.map(\.id))
        try NativeRecordChecks.unique(planTemplates.map { $0.name.lowercased() })
        for template in planTemplates {
            try NativePlanRules.validate(
                NativePlan(
                    name: template.name, kind: template.kind, estimate: template.estimate, category: template.category,
                    note: template.note, costs: template.costs, priority: template.priority, createdAt: .distantPast,
                    updatedAt: .distantPast))
        }
        try NativeRecordChecks.unique(jobs.map(\.id))
        try NativeRecordChecks.unique(habits.map(\.id))
        try NativeRecordChecks.unique(ownedItems.map(\.id))
        for job in jobs { try NativeLifeRules.validate(job) }
        for habit in habits { try NativeLifeRules.validate(habit) }
        for item in ownedItems { try NativeLifeRules.validate(item) }
    }
}

public protocol NativeLifeBookStore: Sendable {
    func read() async throws -> NativeLifeBook
    func save(_ book: NativeLifeBook, expectedRevision: Int) async throws -> NativeLifeBook
}

public protocol NativeFundedPlanStore: NativeLifeBookStore {
    func saveFundedPlan(
        _ plan: NativePlan, expectedRevision: Int, funding: NativePlanFundingPrepared, at instant: Date
    ) async throws -> (book: NativeLifeBook, read: FinancialEngineRead)
}

enum NativeLifeRules {
    static func validate(_ list: NativeShoppingList) throws {
        try NativeRecordChecks.name(list.name)
        try NativeRecordChecks.text(list.note, maximumLength: 1000)
        try NativeRecordChecks.unique(list.items.map(\.id))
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
        try NativeRecordChecks.name(item.name)
        guard DomainText.label(item.unit, maximumLength: 40) == item.unit, item.quantity.isPositive,
            item.taxPercent.map({ !$0.isNegative && $0 <= ExactDecimal(integer: 100) }) ?? true
        else { throw DomainValidationError.invalidValue("shopping item") }
        if let price = item.unitPrice {
            try price.require(currency: currency)
            try NativeRecordChecks.notNegative(price)
        }
        if let discount = item.discount {
            try discount.require(currency: currency)
            try NativeRecordChecks.notNegative(discount)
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
            try NativeRecordChecks.notNegative(estimate)
        }
        if case .reversed(let reason, _) = checkout.state {
            guard DomainText.label(reason, maximumLength: 200) != nil else {
                throw DomainValidationError.invalidValue("checkout correction reason")
            }
        }
    }
}
