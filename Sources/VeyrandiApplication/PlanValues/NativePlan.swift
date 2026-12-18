public import Foundation
public import VeyrandiCore

public enum NativePlanStatus: String, Hashable, Sendable, CaseIterable {
    case draft, active, onHold, completed, cancelled
}

public enum NativeWishlistState: Hashable, Sendable {
    case wanted
    case postponed
    case removed
    case bought(event: EntityID<LedgerEvent>)
    case boughtWithoutRecord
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
