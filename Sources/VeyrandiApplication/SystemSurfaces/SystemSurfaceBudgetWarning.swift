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

    public static func activeIDs(in budgets: [SystemSurfaceBudget]) -> Set<String> {
        Set(budgets.flatMap { budget in budget.envelopes.map { identifier(budget, envelope: $0) } })
    }

    public static func warnings(
        _ budgets: [SystemSurfaceBudget], spaceID: UUID, appLocked: Bool, showAmounts: Bool
    ) -> [SystemSurfaceBudgetWarning] {
        budgets.flatMap { budget in
            budget.envelopes.compactMap { envelope -> SystemSurfaceBudgetWarning? in
                guard envelope.isOver == true else { return nil }
                var disclosure = Disclosure.generic
                if !appLocked, showAmounts, let over = envelope.remaining.map({ $0.money.negated() }) {
                    disclosure = .shown(envelope: envelope.name, over: over)
                }
                return .init(
                    id: identifier(budget, envelope: envelope), disclosure: disclosure,
                    link: .budget(spaceID: spaceID, budgetID: budget.budgetID))
            }
        }
    }

    private static func identifier(_ budget: SystemSurfaceBudget, envelope: SystemSurfaceBudget.Envelope) -> String {
        let start = budget.period.start
        return "warn.\(budget.budgetID.uuidString).\(envelope.id.uuidString).\(start.year)-\(start.month)-\(start.day)"
    }
}
