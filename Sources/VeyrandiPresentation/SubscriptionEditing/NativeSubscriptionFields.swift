public import Foundation
public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeSubscriptionFields: Equatable {
    public let ownerID: EntityID<Subscription>
    public let ruleID: EntityID<RecurrenceRule>
    public let priceID = EntityID<SubscriptionTerms>()
    public let recurrenceID = EntityID<RecurrenceTerms>()
    public let serviceID = EntityID<ServiceInterval>()
    public let original: SubscriptionPlan?
    public var name: String
    public let scope: SpaceID
    public var currency: Currency?
    public var amount = ""
    public var unknownCharge = false
    public var priceVaries = false
    public var lowest = ""
    public var highest = ""
    public var fixedTerm = false
    public var applyFrom = NativeSubscriptionApplyFrom.nextCharge
    public var anchor: FinancialDate
    public var start: FinancialDate
    public var end: FinancialDate
    public var horizonEnd: FinancialDate
    public var cycle = SubscriptionCycle.monthly
    public var interval = 1
    public var weekdays: Set<Int> = [1]
    public var scheduleDay: Int
    public var scheduleMonth: Int
    public var hour: Int?
    public var minute: Int?
    public var missingDay = MissingDayPolicy.lastValidDay
    public var timeZoneIdentifier = TimeZone.current.identifier
    public var accessKind: ServiceIntervalKind?
    public var accessStart: FinancialDate
    public var accessEnd: FinancialDate
    public var kind = SubscriptionKind.other
    public private(set) var service: String?
    public var paymentAccount: EntityID<Account>?
    public var category: EntityID<VeyrandiCore.Category>?
    public var website = ""
    public var reminder = SubscriptionReminder.standard
    public var usage: SubscriptionUsageAnswer?
    public var reactivating = false
    public let today: FinancialDate
    private let prior: SubscriptionTerms?

    public init(original: SubscriptionPlan?, spaceID: SpaceID, day: FinancialDate, locale: Locale) {
        scope = spaceID; scheduleDay = day.day; scheduleMonth = day.month; today = day
        if let profile = original?.subscription.profile {
            kind = profile.kind; service = profile.service
            paymentAccount = profile.paymentAccount?.id; category = profile.category?.id
            website = profile.website?.absoluteString ?? ""; reminder = profile.reminder; usage = profile.usage
        }
        self.original = original; ownerID = original?.subscription.id ?? .init()
        ruleID = original?.rule.id ?? .init(); name = original?.subscription.name ?? ""
        currency = original?.reportingCurrency
        anchor = day; start = day; end = day.addingDaysIfInRange(364) ?? day
        horizonEnd = original?.horizon.end ?? end; accessStart = day; accessEnd = end
        let editStart = original.map { NativeSubscriptionEditing.editStart($0, today: day) } ?? day
        let applied =
            original.flatMap {
                NativeSubscriptionEditing.applyStartIfAvailable(
                    $0, from: .nextCharge, chosen: editStart, today: day)
            } ?? editStart
        let priced = original?.terms.filter { $0.metadata.state.hasFinancialEffect } ?? []
        prior = original?.terms(on: applied) ?? priced.last
        if let term = prior {
            currency = term.currency
            amount = (term.charge.target?.amount.canonicalString ?? "").replacingOccurrences(
                of: ".", with: locale.decimalSeparator ?? ".")
            unknownCharge = term.charge.target == nil
            end = priced.map(\.effective.end).max() ?? term.effective.end
            if let low = term.charge.low, let high = term.charge.high, low != high {
                priceVaries = true
                lowest = LocalizedMoneyInput.compact(low, locale: locale)
                highest = LocalizedMoneyInput.compact(high, locale: locale)
            }
        }
        if let recurrence = original?.recurrence(on: applied)
            ?? original?.recurrences.last(where: { $0.terms.metadata.state.isActive })
        {
            anchor = recurrence.anchor; missingDay = recurrence.terms.settings.missingDay
            timeZoneIdentifier = recurrence.terms.settings.clock.timeZoneIdentifier
            hour = recurrence.terms.settings.clock.hour; minute = recurrence.terms.settings.clock.minute
            switch recurrence.terms.settings.schedule {
            case .daily(let count): cycle = .daily; interval = count
            case .weekly(let count, let days): cycle = .weekly; interval = count; weekdays = days
            case .monthly(let count, let day): cycle = .monthly; interval = count; scheduleDay = day
            case .yearly(let count, let month, let day):
                cycle = .yearly; interval = count; scheduleMonth = month; scheduleDay = day
            case .interval(let days): cycle = .interval; interval = days
            }
        }
        if let original {
            start = editStart
            fixedTerm = end < original.horizon.end
        }
    }

    private var effectiveStart: FinancialDate {
        guard let original, !reactivating else { return start }
        return NativeSubscriptionEditing.applyStartIfAvailable(
            original, from: applyFrom, chosen: start, today: today) ?? start
    }

    private var keptCancellation: SubscriptionCancellation? {
        guard !reactivating, let cancel = original?.subscription.profile.cancellation, effectiveEnd == cancel.day
        else { return nil }
        return cancel
    }

    private var effectiveEnd: FinancialDate {
        if fixedTerm { return end }
        if reactivating { return max(original?.horizon.end ?? end, end) }
        return original?.horizon.end ?? horizonEnd
    }
    public func plan(locale: Locale, at instant: Date) throws -> SubscriptionPlan {
        guard let currency else { throw DomainValidationError.missingReference("subscription currency") }
        let charge = try charge(locale: locale, currency: currency)
        let settings = try RecurrenceSettings(
            schedule: schedule, clock: .init(timeZoneIdentifier: timeZoneIdentifier, hour: hour, minute: minute),
            missingDay: missingDay)
        let profile = try SubscriptionProfile(
            kind: kind, service: service, paymentAccount: paymentAccount.map { .init(spaceID: scope, id: $0) },
            category: category.map { .init(spaceID: scope, id: $0) },
            website: SubscriptionProfile.website(from: website), usage: usage, reminder: reminder,
            cancellation: keptCancellation)
        if let original {
            let change = NativeSubscriptionDatedChange(
                name: name, currency: currency, charge: charge, settings: settings, anchor: anchor,
                dates: try .init(start: effectiveStart, end: effectiveEnd), priceID: priceID,
                recurrenceID: recurrenceID)
            let changed =
                reactivating
                ? try NativeSubscriptionEditing.reactivate(original, change: change, today: today, at: instant)
                : try NativeSubscriptionEditing.datedChange(original, change: change, at: instant)
            guard changed.subscription.profile != profile else { return changed }
            return try NativeSubscriptionEditing.profile(changed, profile: profile, at: instant)
        }
        let metadata = try RecordMetadata(spaceID: scope, createdAt: instant)
        let dates = try FinancialDateRange(start: start, end: effectiveEnd)
        let recurrence = try RecurrenceTerms(
            id: recurrenceID, metadata: metadata, effective: dates, settings: settings)
        let rule = try RecurrenceRule(
            id: ruleID, metadata: metadata, name: name,
            terms: [.init(spaceID: scope, id: recurrenceID)])
        let owner = try Subscription(
            id: ownerID, metadata: metadata, name: name,
            recurrence: .init(spaceID: scope, id: ruleID), profile: profile)
        let terms = try SubscriptionTerms(
            id: priceID, metadata: metadata,
            subscription: .init(spaceID: scope, id: ownerID), effective: dates, currency: currency, charge: charge)
        let access: [ServiceInterval]
        if let accessKind {
            let interval = try ServiceInterval(
                id: serviceID, metadata: metadata,
                subscription: .init(spaceID: scope, id: ownerID),
                dates: .init(start: accessStart, end: accessEnd), kind: accessKind)
            access = [interval]
        } else {
            access = []
        }
        return try .init(
            subscription: owner, rule: rule, recurrences: [.init(terms: recurrence, anchor: anchor)],
            terms: [terms], access: access, reportingCurrency: currency,
            horizon: .init(start: start, end: horizonEnd))
    }
    package var needsName: Bool { name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    package mutating func start(name: String, service: NativeSubscriptionService? = nil) {
        if let service { apply(service) }
        self.name = name
    }

    package mutating func changeCurrency(
        to next: Currency?, restoring: (Currency?, (String, String, String)) -> (String, String, String)
    ) {
        (amount, lowest, highest) = restoring(currency, (amount, lowest, highest))
        currency = next
    }

    package func includesWeekday(_ day: Int) -> Bool { weekdays.contains(day) }

    package mutating func setWeekday(_ day: Int, selected: Bool) {
        if selected { weekdays.insert(day) } else { weekdays.remove(day) }
    }

    public mutating func apply(_ service: NativeSubscriptionService) {
        name = service.name
        apply(kind: service.kind, cycle: service.cycle)
    }

    private mutating func apply(kind: SubscriptionKind, cycle: NativeSubscriptionService.Cycle) {
        self.kind = kind
        interval = 1
        switch cycle {
        case .monthly: self.cycle = .monthly
        case .yearly: self.cycle = .yearly
        }
    }

    public mutating func startReactivation() {
        reactivating = true; fixedTerm = false
        start = today; anchor = today; scheduleDay = today.day; scheduleMonth = today.month
        end = today.addingDaysIfInRange(364) ?? today
    }

}

extension NativeSubscriptionFields {
    public func schedulePreview(locale: Locale, at instant: Date) -> [NativeSchedulePoint]? {
        guard inputIssue(locale: locale) == nil else { return nil }
        do {
            let draft = try plan(locale: locale, at: instant)
            let first = max(effectiveStart, today)
            guard first <= draft.horizon.end else { return [] }
            let dates = try draft.chargeDates(in: .init(start: first, end: draft.horizon.end))
            return dates.prefix(3).map { day in
                let charge = draft.terms(on: day)?.charge
                return NativeSchedulePoint(
                    day: day, amount: charge?.target,
                    estimated: charge?.low != charge?.target || charge?.high != charge?.target)
            }
        } catch {
            return nil
        }
    }

    public func chargeIsValid(locale: Locale) -> Bool {
        guard let currency else { return false }
        do { _ = try charge(locale: locale, currency: currency); return true } catch { return false }
    }

    public func inputIssue(locale: Locale) -> LocalizedStringKey? {
        if needsName { return "Enter a name." }
        guard currency != nil else { return "Choose the charge currency." }
        if !chargeIsValid(locale: locale) {
            return priceVaries ? "Check the charge and its lower and upper limits." : "Enter a valid charge amount."
        }
        if cycle == .weekly && weekdays.isEmpty { return "Choose at least one weekday." }
        if DomainTimeZone.zone(for: timeZoneIdentifier) == nil { return "Choose a valid time zone." }
        if effectiveStart > effectiveEnd || (original == nil && horizonEnd < start) {
            return "Check the renewal dates."
        }
        if accessKind != nil && accessStart > accessEnd { return "Check the access dates." }
        return nil
    }

    private func charge(locale: Locale, currency: Currency) throws -> EstimateRange {
        if unknownCharge {
            if let prior, prior.currency == currency, prior.charge.target == nil { return prior.charge }
            return try .init()
        }
        let money = try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
        let range =
            priceVaries
            ? try NativeSubscriptionEditing.range(
                low: LocalizedMoneyInput.parse(lowest, currency: currency, locale: locale), estimate: money,
                high: LocalizedMoneyInput.parse(highest, currency: currency, locale: locale))
            : try EstimateRange(low: money, target: money, high: money)
        if let prior, prior.currency == currency, prior.charge == range { return prior.charge }
        return range
    }
    private var schedule: RecurrenceSchedule {
        switch cycle {
        case .daily: .daily(every: interval)
        case .weekly: .weekly(every: interval, weekdays: weekdays)
        case .monthly: .monthly(every: interval, day: scheduleDay)
        case .yearly: .yearly(every: interval, month: scheduleMonth, day: scheduleDay)
        case .interval: .interval(days: interval)
        }
    }
}
public enum SubscriptionCycle: String, CaseIterable {
    case daily = "Days", weekly = "Weeks", monthly = "Months", yearly = "Years", interval = "Fixed days"
}

extension NativeSubscriptionFields {
    public mutating func apply(_ brand: NativeServiceBrand) {
        name = brand.name
        service = brand.id
        apply(kind: brand.kind, cycle: brand.cycle)
    }

    public mutating func choose(_ brand: NativeServiceBrand?) {
        service = brand?.id
        if let brand, kind == .other { kind = brand.kind }
    }
}
