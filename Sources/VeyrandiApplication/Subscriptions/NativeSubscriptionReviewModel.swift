public import VeyrandiCore

public struct NativeSubscriptionReviewModel: Sendable {
    public let decisions: [SubscriptionDecisionPoint]
    public let checks: [SubscriptionChargeCheck]
    public let usageDue: [SubscriptionPlan]
    public let couldSave: [SubscriptionCostLine]
    public let overlaps: [SubscriptionOverlap]
    public let exposure: [SubscriptionExposure]
    public let reminders: [NativeSubscriptionReminder]

    public init(book: LedgerBook, today: FinancialDate) throws {
        let plans = book.planning.subscriptions
        decisions = try SubscriptionDecisionPoints.evaluate(plans, accounts: book.accounts, today: today)
        checks = try SubscriptionChargeChecks.evaluate(plans, ledger: book, today: today)
        usageDue = SubscriptionPortfolio.dueForUsageReview(plans, today: today)
        couldSave = try SubscriptionPortfolio.couldSave(plans, today: today)
        overlaps = try SubscriptionPortfolio.overlaps(plans, today: today)
        exposure = try SubscriptionPortfolio.exposure(plans, accounts: book.accounts, today: today)
        reminders = try NativeSubscriptionReminders.schedule(plans, today: today)
    }

    public static func ifAvailable(book: LedgerBook, today: FinancialDate) -> NativeSubscriptionReviewModel? {
        do { return try NativeSubscriptionReviewModel(book: book, today: today) } catch { return nil }
    }
}
