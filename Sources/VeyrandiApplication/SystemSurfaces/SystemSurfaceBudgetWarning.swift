public import Foundation
public import VeyrandiCore

public struct SystemSurfaceBudgetWarning: Hashable, Sendable {
    public enum Disclosure: Hashable, Sendable {
        case generic
        case shown(envelope: String, over: Money)
    }

    public let id: String
    public let disclosure: Disclosure
    public let link: SystemSurfaceLink?

    public static func warnings(
        _ budgets: [SystemSurfaceBudget], spaceID: UUID, appLocked: Bool, showAmounts: Bool
    ) -> [SystemSurfaceBudgetWarning] {
        budgets.flatMap { budget in
            budget.envelopes.compactMap { envelope -> SystemSurfaceBudgetWarning? in
                guard envelope.isOver == true else { return nil }
                let start = budget.period.start
                let period = "\(start.year)-\(start.month)-\(start.day)"
                let id = "warn.\(budget.budgetID.uuidString).\(envelope.id.uuidString).\(period)"
                var disclosure = Disclosure.generic
                if !appLocked, showAmounts, let over = envelope.remaining.flatMap({ try? $0.money.negated() }) {
                    disclosure = .shown(envelope: envelope.name, over: over)
                }
                return .init(
                    id: id, disclosure: disclosure, link: .budget(spaceID: spaceID, budgetID: budget.budgetID))
            }
        }
    }
}
