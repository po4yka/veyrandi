import Foundation
public import VeyrandiCore

public struct SystemSurfaceDueReminder: Hashable, Sendable {
    public enum Disclosure: Hashable, Sendable {
        case generic
        case shown(title: String, amount: SystemSurfaceAmount?, accountName: String?)
        case hidden(title: String, accountName: String?)
        case monthlyReview
    }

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

    public let id: String
    public let fireDay: FinancialDate
    public let fireHour: Int
    public let dueDate: FinancialDate
    public let disclosure: Disclosure
    public let link: SystemSurfaceLink?
    public var leadDays: Int { fireDay.days(to: dueDate) }

    public static func reminders(  // swiftlint:disable:this function_parameter_count
        _ content: SystemSurfaceContent?, day: FinancialDate, amountsHidden: Bool, appLocked: Bool,
        showAmounts: Bool, plan: Plan = .init()
    ) -> [SystemSurfaceDueReminder] {
        guard let content else { return [] }
        let due = content.upcoming.items.compactMap { item -> SystemSurfaceDueReminder? in
            let isRenewal = item.kind == .subscription
            guard isRenewal ? plan.renewals : plan.upcoming, item.date > day else { return nil }
            let leadDay: FinancialDate
            do {
                leadDay = try item.date.adding(days: -(isRenewal ? renewalLeadDays : plan.leadDays))
            } catch {
                NativeFailureLog.record("system surface due reminder lead day", error)
                return nil
            }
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

    private static func monthlyReviews(day: FinancialDate, hour: Int, spaceID: UUID) -> [SystemSurfaceDueReminder] {
        let upcoming = (0..<6).compactMap { offset -> FinancialDate? in
            let months = day.year * 12 + day.month + offset
            return FinancialDate(checkedYear: months / 12, month: months % 12 + 1, day: 1)
        }
        return ((day.day == 1 ? [day] : []) + upcoming).map { first in
            .init(
                id: "due.monthly-review.\(first.year).\(first.month)", fireDay: first, fireHour: hour, dueDate: first,
                disclosure: .monthlyReview, link: .overview(spaceID: spaceID))
        }
    }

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
