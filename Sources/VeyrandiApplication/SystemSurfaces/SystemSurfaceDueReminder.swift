import Foundation
public import VeyrandiCore

/// One reminder, already projected for privacy. The notification adapter schedules it at `fireHour` local time on
/// `fireDay`.
public struct SystemSurfaceDueReminder: Hashable, Sendable {
    public enum Disclosure: Hashable, Sendable {
        /// "Planned payment" and "Due tomorrow." with no name and no amount.
        case generic
        case shown(title: String, amount: SystemSurfaceAmount?, accountName: String?)
        /// Hidden mode: the title without the amount.
        case hidden(title: String, accountName: String?)
        /// The first day of a month: no name and no amount in any privacy mode.
        case monthlyReview
    }

    /// Which reminders the person asked for, and when.
    public struct Plan: Hashable, Sendable {
        public let upcoming: Bool
        public let renewals: Bool
        public let monthlyReview: Bool
        public let leadDays: Int
        public let hour: Int

        public init(
            upcoming: Bool = true, renewals: Bool = true, monthlyReview: Bool = false, leadDays: Int = 1, hour: Int = 9
        ) {
            self.upcoming = upcoming
            self.renewals = renewals
            self.monthlyReview = monthlyReview
            self.leadDays = leadDays
            self.hour = hour
        }

        public init(_ preferences: SystemSurfacePreferences) {
            self.init(
                upcoming: preferences.upcomingReminders, renewals: preferences.renewalReminders,
                monthlyReview: preferences.monthlyReview, leadDays: preferences.upcomingLeadDays,
                hour: preferences.upcomingHour)
        }
    }

    public static let renewalLeadDays = 3

    /// A stable request identifier from the upcoming item. It holds only letters, digits, ".", and "-".
    public let id: String
    /// The first day on which the reminder can fire: the lead day, or today when the lead day is past.
    public let fireDay: FinancialDate
    public let fireHour: Int
    public let dueDate: FinancialDate
    public let disclosure: Disclosure
    public let link: SystemSurfaceLink?
    /// Whole days from the fire day to the due date.
    public var leadDays: Int { fireDay.days(to: dueDate) }

    /// The reminders whose due date is after `day`, by fire day and then identifier.
    public static func reminders(  // swiftlint:disable:this function_parameter_count
        _ content: SystemSurfaceContent?, day: FinancialDate, amountsHidden: Bool, appLocked: Bool,
        showAmounts: Bool, plan: Plan = .init()
    ) -> [SystemSurfaceDueReminder] {
        guard let content else { return [] }
        let due = content.upcoming.items.compactMap { item -> SystemSurfaceDueReminder? in
            let isRenewal = item.kind == .subscription
            // A lead day that is already past moves to today, so a payment that the person added late still gets
            // its reminder on a day before the due date. On the due date nothing is left to announce.
            guard isRenewal ? plan.renewals : plan.upcoming, item.date > day,
                let leadDay = try? item.date.adding(days: -(isRenewal ? renewalLeadDays : plan.leadDays))
            else { return nil }
            let fireDay = max(leadDay, day)
            let disclosure: Disclosure =
                appLocked || !showAmounts
                ? .generic
                : amountsHidden
                    ? .hidden(title: item.title, accountName: item.accountName)
                    : .shown(title: item.title, amount: item.amount, accountName: item.accountName)
            return .init(
                id: identifier(item.id), fireDay: fireDay, fireHour: plan.hour, dueDate: item.date,
                disclosure: disclosure, link: link(item, spaceID: content.spaceID))
        }
        let reviews = plan.monthlyReview ? monthlyReviews(day: day, hour: plan.hour, spaceID: content.spaceID) : []
        return (due + reviews).sorted { ($0.fireDay, $0.id) < ($1.fireDay, $1.id) }
    }

    /// The next six first days of a month, so a long absence does not lose a review. On a first day this also includes
    /// today: its hour may still be ahead.
    private static func monthlyReviews(day: FinancialDate, hour: Int, spaceID: UUID) -> [SystemSurfaceDueReminder] {
        let upcoming = (0..<6).compactMap { offset -> FinancialDate? in
            let months = day.year * 12 + day.month + offset
            return try? FinancialDate(year: months / 12, month: months % 12 + 1, day: 1)
        }
        return ((day.day == 1 ? [day] : []) + upcoming).map { first in
            .init(
                id: "due.monthly-review.\(first.year).\(first.month)", fireDay: first, fireHour: hour, dueDate: first,
                disclosure: .monthlyReview, link: .overview(spaceID: spaceID))
        }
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
