public import Foundation
public import VeyrandiCore

public struct NativePlanTemplate: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var kind: PlanKind
    public var category: EntityID<VeyrandiCore.Category>?
    public var estimate: Money?
    public var costs: [NativePlanCost]
    public var priority: NativePlanPriority
    public var note: String?

    public init(
        id: UUID = UUID(), name: String, kind: PlanKind, category: EntityID<VeyrandiCore.Category>? = nil,
        estimate: Money? = nil, costs: [NativePlanCost] = [], priority: NativePlanPriority = .normal,
        note: String? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.category = category
        self.estimate = estimate
        self.costs = costs
        self.priority = priority
        self.note = note
    }
}
