/// The person's choices for system surfaces. Every choice discloses less by default.
public struct SystemSurfacePreferences: Hashable, Sendable, Codable {
    public var lockScreenOutput: SystemSurfaceLockScreenOutput
    /// Reminders for upcoming payments, separate from the daily logging reminder.
    public var upcomingReminders: Bool
    /// Upcoming reminders show the title and the amount instead of generic text.
    public var notificationAmounts: Bool
    /// Subscription renewals, three days before each one.
    public var renewalReminders: Bool
    /// A reminder on the first day of each month.
    public var monthlyReview: Bool
    /// A warning when an envelope goes over its limit, once for each envelope and period.
    public var budgetWarnings: Bool
    /// The days before an upcoming payment. The upcoming list has no payment on its own due day, so 1 is the least.
    public var upcomingLeadDays: Int
    /// The local hour of each reminder.
    public var upcomingHour: Int

    public init(
        lockScreenOutput: SystemSurfaceLockScreenOutput = .generic, upcomingReminders: Bool = false,
        notificationAmounts: Bool = false, renewalReminders: Bool = false, monthlyReview: Bool = false,
        budgetWarnings: Bool = false, upcomingLeadDays: Int = 1, upcomingHour: Int = 9
    ) {
        self.lockScreenOutput = lockScreenOutput
        self.upcomingReminders = upcomingReminders
        self.notificationAmounts = notificationAmounts
        self.renewalReminders = renewalReminders
        self.monthlyReview = monthlyReview
        self.budgetWarnings = budgetWarnings
        self.upcomingLeadDays = upcomingLeadDays
        self.upcomingHour = upcomingHour
    }

    public static let fresh = Self()
    public static let leadDayChoices = [1, 2, 3]
    public static let hourChoices = [8, 9, 12, 18]
}
