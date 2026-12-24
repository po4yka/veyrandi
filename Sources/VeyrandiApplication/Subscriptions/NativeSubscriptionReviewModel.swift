public import VeyrandiCore

public struct NativeSubscriptionUsage: Hashable, Sendable, Identifiable {
    public enum Answer: Hashable, Sendable { case open, inUse, notUsed }

    public let plan: SubscriptionPlan
    public let cost: SubscriptionCostLine
    public let answer: Answer
    public var id: EntityID<Subscription> { cost.subscription }
}

public struct NativeSubscriptionLane: Hashable, Sendable, Identifiable {
    public let id: EntityID<Subscription>
    public let name: String
    public let charges: [FinancialDate]
    public let decisions: [SubscriptionDecisionPoint]
    public let reminders: [FinancialDate]
}

public struct NativeSubscriptionReviewModel: Sendable {
    public let usages: [NativeSubscriptionUsage]
    public let nextQuestion: FinancialDate?
    public let couldSave: [SubscriptionCostLine]
    public let couldSaveTotals: [Money]
    public let window: FinancialDateRange
    public let lanes: [NativeSubscriptionLane]
    public let checks: [SubscriptionChargeCheck]
    public let overlaps: [SubscriptionOverlap]
    public let exposure: [SubscriptionExposure]

    public var answered: Int { usages.count { $0.answer != .open } }

    public init(book: LedgerBook, today: FinancialDate) throws {
        let plans = book.planning.subscriptions
        try self.init(
            plans: plans, accounts: book.accounts,
            checks: SubscriptionChargeChecks.evaluate(plans, ledger: book, today: today), today: today)
    }

    init(
        plans: [SubscriptionPlan], accounts: [Account], checks: [SubscriptionChargeCheck], today: FinancialDate
    ) throws {
        usages = try Self.usages(plans, today: today)
        nextQuestion = try Self.nextQuestion(usages)
        couldSave = try SubscriptionPortfolio.couldSave(plans, today: today)
        couldSaveTotals = try Self.savings(couldSave, of: usages)
        window = try .init(start: today, end: today.adding(days: SubscriptionDecisionPoints.horizonDays))
        lanes = try Self.lanes(plans, accounts: accounts, window: window)
        self.checks = checks
        overlaps = try SubscriptionPortfolio.overlaps(plans, today: today)
        exposure = try SubscriptionPortfolio.exposure(plans, accounts: accounts, today: today)
    }

    public static func ifAvailable(book: LedgerBook, today: FinancialDate) -> NativeSubscriptionReviewModel? {
        do { return try NativeSubscriptionReviewModel(book: book, today: today) } catch { return nil }
    }

    private static func savings(
        _ lines: [SubscriptionCostLine], of usages: [NativeSubscriptionUsage]
    ) throws -> [Money] {
        guard lines.isEmpty, let currency = usages.lazy.compactMap(\.cost.yearly).first?.currency else {
            return try SubscriptionPortfolio.totals(lines.compactMap(\.yearly))
        }
        return [try Money("0", currency: currency)]
    }

    private static func usages(_ plans: [SubscriptionPlan], today: FinancialDate) throws -> [NativeSubscriptionUsage] {
        let due = Set(SubscriptionPortfolio.dueForUsageReview(plans, today: today).map(\.subscription.id))
        let owners = Dictionary(plans.map { ($0.subscription.id, $0) }, uniquingKeysWith: { first, _ in first })
        return try SubscriptionPortfolio.lines(plans, today: today).compactMap { line in
            owners[line.subscription].map { plan in
                let answer: NativeSubscriptionUsage.Answer =
                    due.contains(line.subscription)
                    ? .open : plan.subscription.profile.usage?.inUse == false ? .notUsed : .inUse
                return .init(plan: plan, cost: line, answer: answer)
            }
        }
    }

    private static func nextQuestion(_ usages: [NativeSubscriptionUsage]) throws -> FinancialDate? {
        try usages.filter { $0.answer == .inUse }.compactMap(\.plan.subscription.profile.usage?.day).min()?
            .adding(days: SubscriptionPortfolio.usageIntervalDays + 1)
    }

    private static func lanes(
        _ plans: [SubscriptionPlan], accounts: [Account], window: FinancialDateRange
    ) throws -> [NativeSubscriptionLane] {
        let today = window.start
        let decisions = Dictionary(
            grouping: try SubscriptionDecisionPoints.evaluate(plans, accounts: accounts, today: today),
            by: \.subscription)
        let reminders = Dictionary(
            grouping: try NativeSubscriptionReminders.schedule(plans, today: today), by: \.subscription)
        return try plans.filter { $0.isLive(on: today) }.map { plan in
            let id = plan.subscription.id
            return NativeSubscriptionLane(
                id: id, name: plan.subscription.name,
                charges: try plan.chargeDates(in: window).filter { plan.access(.trial, on: $0) == nil },
                decisions: decisions[id] ?? [], reminders: (reminders[id] ?? []).map(\.remindOn))
        }
        .filter { !$0.charges.isEmpty || !$0.decisions.isEmpty }
        .sorted { $0.order(window) < $1.order(window) }
    }
}

public extension [NativeSubscriptionUsage] {
    func question(after id: EntityID<Subscription>?) -> NativeSubscriptionUsage? {
        let next = firstIndex { $0.id == id }.map { $0 + 1 } ?? 0
        return (self[next...] + self[..<next]).first { $0.answer == .open }
    }
}

private extension NativeSubscriptionLane {
    func order(_ window: FinancialDateRange) -> (Int, FinancialDate, String) {
        (decisions.isEmpty ? 1 : 0, decisions.first?.decideBy ?? charges.first ?? window.end, name)
    }
}
