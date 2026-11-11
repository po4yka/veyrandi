public import Foundation
public import VeyrandiCore

/// A notification for an envelope that is over its limit in the current period (DESIGN.md section 12). Its
/// identifier names the budget, the envelope, and the period start, so the center sends it once for each period.
public struct SystemSurfaceBudgetWarning: Hashable, Sendable {
    public enum Disclosure: Hashable, Sendable {
        /// No name and no amount: the permission is off, or the app lock is on.
        case generic
        /// The envelope name and the overspend, a positive amount.
        case shown(envelope: String, over: Money)
    }

    public let id: String
    public let disclosure: Disclosure
    public let link: SystemSurfaceLink?

    /// The warnings of the over envelopes. An envelope with an unknown status, as in hidden mode, gives none.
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
