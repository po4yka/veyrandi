#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionFields {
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

        init(original: SubscriptionPlan?, spaceID: SpaceID, day: FinancialDate, locale: Locale) {
            scope = spaceID; scheduleDay = day.day; scheduleMonth = day.month
            self.original = original; ownerID = original?.subscription.id ?? .init()
            ruleID = original?.rule.id ?? .init(); name = original?.subscription.name ?? ""
            currency = original?.reportingCurrency
            anchor = day; start = day; end = (try? day.adding(days: 364)) ?? day
            horizonEnd = original?.horizon.end ?? end; accessStart = day; accessEnd = end
            if let term = original?.terms.last(where: { $0.metadata.state.hasFinancialEffect }) {
                currency = term.currency
                amount = (term.charge.target?.amount.canonicalString ?? "").replacingOccurrences(
                    of: ".", with: locale.decimalSeparator ?? ".")
                unknownCharge = term.charge.target == nil
                end = term.effective.end
            }
            if let recurrence = original?.recurrences.last(where: { $0.terms.metadata.state.isActive }) {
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
        }
        func plan(locale: Locale, at instant: Date) throws -> SubscriptionPlan {
            guard let currency else { throw DomainValidationError.missingReference("subscription currency") }
            let charge = try charge(locale: locale, currency: currency)
            let settings = try RecurrenceSettings(
                schedule: schedule, clock: .init(timeZoneIdentifier: timeZoneIdentifier, hour: hour, minute: minute),
                missingDay: missingDay)
            if let original {
                return try NativeSubscriptionEditing.datedChange(
                    original,
                    change: .init(
                        name: name, currency: currency, charge: charge, settings: settings, anchor: anchor,
                        dates: .init(start: start, end: end), priceID: priceID, recurrenceID: recurrenceID), at: instant
                )
            }
            let metadata = try RecordMetadata(spaceID: scope, createdAt: instant)
            let dates = try FinancialDateRange(start: start, end: end)
            let recurrence = try RecurrenceTerms(
                id: recurrenceID, metadata: metadata, effective: dates, settings: settings)
            let rule = try RecurrenceRule(
                id: ruleID, metadata: metadata, name: name,
                terms: [.init(spaceID: scope, id: recurrenceID)])
            let owner = try Subscription(
                id: ownerID, metadata: metadata, name: name,
                recurrence: .init(spaceID: scope, id: ruleID))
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
        private func charge(locale: Locale, currency: Currency) throws -> EstimateRange {
            let prior = original?.terms.last { $0.metadata.state.hasFinancialEffect }
            if unknownCharge {
                if let prior, prior.currency == currency, prior.charge.target == nil { return prior.charge }
                return try .init()
            }
            let money = try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
            if let prior, prior.currency == currency, prior.charge.target == money { return prior.charge }
            return try .init(low: money, target: money, high: money)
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
