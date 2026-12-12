#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionFields: Equatable {
        let ownerID: EntityID<Subscription>
        let ruleID: EntityID<RecurrenceRule>
        let priceID = EntityID<SubscriptionTerms>()
        let recurrenceID = EntityID<RecurrenceTerms>()
        let serviceID = EntityID<ServiceInterval>()
        let original: SubscriptionPlan?
        var name: String
        let scope: SpaceID
        var currency: Currency?
        var amount = ""
        var unknownCharge = false
        var priceVaries = false
        var lowest = ""
        var highest = ""
        var fixedTerm = false
        var applyFrom = NativeSubscriptionApplyFrom.nextCharge
        var anchor: FinancialDate
        var start: FinancialDate
        var end: FinancialDate
        var horizonEnd: FinancialDate
        var cycle = SubscriptionCycle.monthly
        var interval = 1
        var weekdays: Set<Int> = [1]
        var scheduleDay: Int
        var scheduleMonth: Int
        var hour: Int?
        var minute: Int?
        var missingDay = MissingDayPolicy.lastValidDay
        var timeZoneIdentifier = TimeZone.current.identifier
        var accessKind: ServiceIntervalKind?
        var accessStart: FinancialDate
        var accessEnd: FinancialDate
        var kind = SubscriptionKind.other
        var paymentAccount: EntityID<Account>?
        var category: EntityID<VeyrandiCore.Category>?
        var website = ""
        var reminder = SubscriptionReminder.standard
        var usage: SubscriptionUsageAnswer?
        var reactivating = false
        let today: FinancialDate
        private let prior: SubscriptionTerms?

        init(original: SubscriptionPlan?, spaceID: SpaceID, day: FinancialDate, locale: Locale) {
            scope = spaceID; scheduleDay = day.day; scheduleMonth = day.month; today = day
            if let profile = original?.subscription.profile {
                kind = profile.kind; paymentAccount = profile.paymentAccount?.id; category = profile.category?.id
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
                    lowest = NativePlanText.input(low, locale: locale)
                    highest = NativePlanText.input(high, locale: locale)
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
        func plan(locale: Locale, at instant: Date) throws -> SubscriptionPlan {
            guard let currency else { throw DomainValidationError.missingReference("subscription currency") }
            let charge = try charge(locale: locale, currency: currency)
            let settings = try RecurrenceSettings(
                schedule: schedule, clock: .init(timeZoneIdentifier: timeZoneIdentifier, hour: hour, minute: minute),
                missingDay: missingDay)
            let profile = try SubscriptionProfile(
                kind: kind, paymentAccount: paymentAccount.map { .init(spaceID: scope, id: $0) },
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
        mutating func apply(_ service: NativeSubscriptionService) {
            name = service.name
            kind = service.kind
            interval = 1
            switch service.cycle {
            case .monthly: cycle = .monthly
            case .yearly: cycle = .yearly
            }
        }

        mutating func startReactivation() {
            reactivating = true; fixedTerm = false
            start = today; anchor = today; scheduleDay = today.day; scheduleMonth = today.month
            end = today.addingDaysIfInRange(364) ?? today
        }

    }

    extension NativeSubscriptionFields {
        func schedulePreview(locale: Locale, at instant: Date) -> [NativeSchedulePoint]? {
            guard inputIssue(locale: locale) == nil else { return nil }
            do {
                let draft = try plan(locale: locale, at: instant)
                let first = max(effectiveStart, today)
                guard first <= draft.horizon.end else { return [] }
                let dates = try draft.chargeDates(in: .init(start: first, end: draft.horizon.end))
                return dates.lazy.filter { draft.access(.trial, on: $0) == nil }.prefix(3).map { day in
                    let charge = draft.terms(on: day)?.charge
                    return NativeSchedulePoint(
                        day: day, amount: charge?.target,
                        estimated: charge?.low != charge?.target || charge?.high != charge?.target)
                }
            } catch {
                return nil
            }
        }

        func chargeIsValid(locale: Locale) -> Bool {
            guard let currency else { return false }
            do { _ = try charge(locale: locale, currency: currency); return true } catch { return false }
        }

        func inputIssue(locale: Locale) -> LocalizedStringKey? {
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a name." }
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
    enum SubscriptionCycle: String, CaseIterable {
        case daily = "Days", weekly = "Weeks", monthly = "Months", yearly = "Years", interval = "Fixed days"
    }
#endif
