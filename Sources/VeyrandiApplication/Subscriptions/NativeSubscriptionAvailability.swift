public import Foundation
public import VeyrandiCore

extension NativeSubscriptionPreparation {
    public static func prepareIfAvailable(
        _ review: NativeSubscriptionReview, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) -> NativeSubscriptionPrepared? {
        do { return try prepare(review, read: read, deviceID: deviceID, at: instant) } catch { return nil }
    }
}

extension NativeSubscriptionEditing {
    public static func answeringUsageIfAvailable(
        _ plan: SubscriptionPlan, inUse: Bool, today: FinancialDate, at instant: Date
    ) -> SubscriptionPlan? {
        do {
            let profile = try plan.subscription.profile.with(usage: .some(.init(inUse: inUse, day: today)))
            return try Self.profile(plan, profile: profile, at: instant)
        } catch { return nil }
    }
}

extension SubscriptionProfile {
    public static func isValidWebsite(_ text: String) -> Bool {
        do { return try website(from: text) != nil } catch { return false }
    }
}

extension NativeSubscriptionTypeCosts {
    public static func typesIfAvailable(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan]
    ) -> [NativeSubscriptionTypeCost]? {
        do { return try make(plan: plan, owners: owners) } catch { return nil }
    }

    public static func monthlyIfAvailable(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan]
    ) -> [NativeSubscriptionTypeMonth]? {
        do { return try monthly(plan: plan, owners: owners) } catch { return nil }
    }

    public static func comparisonIfAvailable(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan], ledger: LedgerBook, today: FinancialDate
    ) -> NativeSubscriptionYearComparison? {
        do { return try comparison(plan: plan, owners: owners, ledger: ledger, today: today) } catch { return nil }
    }

    public static func cumulativeIfAvailable(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan], ledger: LedgerBook, today: FinancialDate
    ) -> NativeSubscriptionCumulative? {
        do { return try cumulative(plan: plan, owners: owners, ledger: ledger, today: today) } catch { return nil }
    }
}

extension NativeSubscriptionStatus {
    public static func comingUpIfAvailable(
        _ plan: SubscriptionPlan, on day: FinancialDate
    ) -> [NativeSubscriptionComingUp]? {
        do { return try comingUp(plan, on: day) } catch { return nil }
    }

    public static func paidThisYearIfAvailable(
        _ plan: SubscriptionPlan, read: FinancialEngineRead, on day: FinancialDate, rates: [ExchangeRateBasis]
    ) -> Money? {
        do { return try paidThisYear(plan, read: read, on: day, rates: rates) } catch { return nil }
    }
}

extension SubscriptionPlan {
    public func changingChargeLinkIfAvailable(
        _ component: EntityID<EventComponent>, linked: Bool, book: LedgerBook, on day: FinancialDate, at instant: Date
    ) -> SubscriptionPlan? {
        do { return try changingChargeLink(component, linked: linked, book: book, on: day, at: instant) } catch {
            return nil
        }
    }
}

extension NativeSubscriptionDiscoveryReview {
    public static func foundIfAvailable(
        read: FinancialEngineRead, today: FinancialDate, dismissed: Set<SubscriptionPattern>
    ) -> [NativeSubscriptionFound]? {
        do { return try found(read: read, today: today, dismissed: dismissed) } catch { return nil }
    }

    public static func planIfAvailable(
        _ found: NativeSubscriptionFound, spaceID: SpaceID, today: FinancialDate, at instant: Date
    ) -> SubscriptionPlan? {
        do { return try plan(found, spaceID: spaceID, today: today, at: instant) } catch { return nil }
    }
}

extension NativeSubscriptionEditing {
    public static func applyStartIfAvailable(
        _ original: SubscriptionPlan, from choice: NativeSubscriptionApplyFrom, chosen: FinancialDate,
        today: FinancialDate
    ) -> FinancialDate? {
        do {
            return try applyStart(original, from: choice, chosen: chosen, today: today)
        } catch {
            return nil
        }
    }
}

extension NativeSubscriptionStatus {
    public static func nextChargeIfAvailable(_ plan: SubscriptionPlan, after day: FinancialDate) -> FinancialDate? {
        do {
            return try nextCharge(plan, after: day)
        } catch {
            return nil
        }
    }
}

extension NativeSubscriptionMonthShare {
    public static func calculateIfAvailable(
        read: FinancialEngineRead, today: FinancialDate, currency: Currency, rates: [ExchangeRateBasis],
        averageMonth: ExactQuantity
    ) -> NativeSubscriptionMonthShare? {
        do {
            return try calculate(
                read: read, today: today, currency: currency, rates: rates, averageMonth: averageMonth)
        } catch {
            return nil
        }
    }
}
