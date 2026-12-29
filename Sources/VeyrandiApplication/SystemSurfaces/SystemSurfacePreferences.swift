public struct SystemSurfacePreferences: Hashable, Sendable, Codable {
    public var upcomingReminders: Bool
    public var renewalReminders: Bool
    public var monthlyReview: Bool
    public var budgetWarnings: Bool
    public var tripLiveActivity: Bool
    public var upcomingLeadDays: Int
    public var upcomingHour: Int
    public var searchNames: Bool

    public init(
        upcomingReminders: Bool = false, renewalReminders: Bool = false, monthlyReview: Bool = false,
        budgetWarnings: Bool = false, tripLiveActivity: Bool = false, upcomingLeadDays: Int = 1,
        upcomingHour: Int = 9, searchNames: Bool = false
    ) {
        self.upcomingReminders = upcomingReminders
        self.renewalReminders = renewalReminders
        self.monthlyReview = monthlyReview
        self.budgetWarnings = budgetWarnings
        self.tripLiveActivity = tripLiveActivity
        self.upcomingLeadDays = upcomingLeadDays
        self.upcomingHour = upcomingHour
        self.searchNames = searchNames
    }

    public static let fresh = Self()
    public static let leadDayChoices = [1, 2, 3]
    public static let hourChoices = [8, 9, 12, 18]
}
