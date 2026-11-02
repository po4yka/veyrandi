import Foundation
public import VeyrandiCore

/// A reminder before a planned charge. It is a plan for a notification, not evidence that one was delivered.
public struct NativeSubscriptionReminder: Hashable, Sendable, Identifiable {
    public let subscription: EntityID<Subscription>
    public let name: String
    public let charge: FinancialDate
    public let remindOn: FinancialDate
    public var id: String { "\(subscription.rawValue.uuidString)/\(charge.year)-\(charge.month)-\(charge.day)" }
}

/// The reminders of the next charges (F-066). A subscription uses its own lead time, the standard lead time,
/// or none; a reminder day before today is not planned.
public enum NativeSubscriptionReminders {
    /// The standard lead time in days, used when a subscription keeps the standard reminder.
    public static let standardDays = 1
    /// Reminders are planned for charges in this many days from today.
    public static let windowDays = 60

    public static func schedule(
        _ plans: [SubscriptionPlan], today: FinancialDate
    ) throws -> [NativeSubscriptionReminder] {
        let window = try FinancialDateRange(start: today, end: today.adding(days: windowDays))
        var reminders: [NativeSubscriptionReminder] = []
        for plan in plans where plan.isLive(on: today) {
            let lead: Int
            switch plan.subscription.profile.reminder {
            case .off: continue
            case .standard: lead = standardDays
            case .daysBefore(let days): lead = days
            }
            for charge in try plan.chargeDates(in: window) where plan.access(.trial, on: charge) == nil {
                let day = try charge.adding(days: -lead)
                guard day >= today else { continue }
                reminders.append(
                    .init(
                        subscription: plan.subscription.id, name: plan.subscription.name, charge: charge,
                        remindOn: day))
            }
        }
        return reminders.sorted { ($0.remindOn, $0.name) < ($1.remindOn, $1.name) }
    }
}
