import Foundation
public import VeyrandiCore

/// One upcoming-due reminder, already projected for privacy. The notification adapter schedules it at 09:00
/// local time on `fireDay`.
public struct SystemSurfaceDueReminder: Hashable, Sendable {
    public enum Disclosure: Hashable, Sendable {
        /// "Planned payment" and "Due tomorrow." with no name and no amount.
        case generic
        case shown(title: String, amount: SystemSurfaceAmount?, accountName: String?)
        /// Hidden mode: the title without the amount.
        case hidden(title: String, accountName: String?)
    }

    /// A stable request identifier from the upcoming item. It holds only letters, digits, ".", and "-".
    public let id: String
    /// The day before the due date.
    public let fireDay: FinancialDate
    public let dueDate: FinancialDate
    public let disclosure: Disclosure
    public let link: SystemSurfaceLink?

    /// The reminders that can still fire on `day` or later, by fire day and then identifier.
    public static func reminders(
        _ content: SystemSurfaceContent?, day: FinancialDate, amountsHidden: Bool, appLocked: Bool,
        showAmounts: Bool
    ) -> [SystemSurfaceDueReminder] {
        guard let content else { return [] }
        return content.upcoming.items.compactMap { item -> SystemSurfaceDueReminder? in
            guard let fireDay = try? item.date.adding(days: -1), fireDay >= day else { return nil }
            let disclosure: Disclosure =
                appLocked || !showAmounts
                ? .generic
                : amountsHidden
                    ? .hidden(title: item.title, accountName: item.accountName)
                    : .shown(title: item.title, amount: item.amount, accountName: item.accountName)
            return .init(
                id: identifier(item.id), fireDay: fireDay, dueDate: item.date, disclosure: disclosure,
                link: link(item, spaceID: content.spaceID))
        }.sorted { ($0.fireDay, $0.id) < ($1.fireDay, $1.id) }
    }

    /// Item identifiers such as "subscription:<UUID>:<date>" use ":", which a request identifier does not allow.
    /// Each other character outside the safe set becomes "-".
    static func identifier(_ itemID: String) -> String {
        let safe = itemID.unicodeScalars.map { scalar -> String in
            if scalar == ":" { return "." }
            let allowed = scalar.isASCII && (scalar.properties.isAlphabetic || ("0"..."9").contains(scalar))
            return allowed || scalar == "." || scalar == "-" ? String(scalar) : "-"
        }
        return "due." + safe.joined()
    }

    private static func link(_ item: SystemSurfaceUpcoming.Item, spaceID: UUID) -> SystemSurfaceLink? {
        if let event = item.eventID { return .record(spaceID: spaceID, eventID: event) }
        if let subscription = item.subscriptionID {
            return .subscription(spaceID: spaceID, subscriptionID: subscription)
        }
        return nil
    }
}
