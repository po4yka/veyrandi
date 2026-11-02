/// The person's choices for system surfaces. Every choice discloses less by default.
public struct SystemSurfacePreferences: Hashable, Sendable, Codable {
    public var lockScreenOutput: SystemSurfaceLockScreenOutput
    /// Reminders for upcoming payments, separate from the daily logging reminder.
    public var upcomingReminders: Bool
    /// Upcoming reminders show the title and the amount instead of generic text.
    public var notificationAmounts: Bool

    public init(
        lockScreenOutput: SystemSurfaceLockScreenOutput = .generic, upcomingReminders: Bool = false,
        notificationAmounts: Bool = false
    ) {
        self.lockScreenOutput = lockScreenOutput
        self.upcomingReminders = upcomingReminders
        self.notificationAmounts = notificationAmounts
    }

    public static let fresh = Self()
}
