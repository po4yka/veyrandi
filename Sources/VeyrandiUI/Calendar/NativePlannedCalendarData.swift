#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlannedCalendarData: Sendable {
        let today: FinancialDate
        let items: [NativePlannedItem]
        let month: NativePlannedMonth
        let groups: [NativePlannedDay]
        let cost: NativeSubscriptionMonthCost
        let plan: NativeSubscriptionPlan
        let wholeMonth: NativePlannedDay
        let handledDay: NativePlannedDay
        let stillToComeDay: NativePlannedDay
        let hours: NativePlannedHours
    }

    struct NativePlannedHours: Sendable {
        let month: ExactRational?
        let handled: ExactRational?
        let stillToCome: ExactRational?
        let costTotal: ExactRational?
        let forecast: ExactRational?
        let costShares: [EntityID<Subscription>: Int]?
    }

    struct NativePlannedCalendarRequest: Sendable {
        struct Key: Hashable {
            let basis: CalculationReadBasis
            let today: FinancialDate
            let month: NativeStoryMonth
            let currency: Currency?
            let firstWeekday: Int
            let lifeTime: NativeLifeTime?
        }

        let read: FinancialEngineRead
        let today: FinancialDate
        let month: NativeStoryMonth
        let currency: Currency?
        let firstWeekday: Int
        let lifeTime: NativeLifeTime?

        var key: Key {
            .init(
                basis: read.basis, today: today, month: month, currency: currency, firstWeekday: firstWeekday,
                lifeTime: lifeTime)
        }

        private func hours(_ parts: [(amount: Money, date: FinancialDate)]) -> ExactRational? {
            guard let lifeTime else { return nil }
            var sum: ExactRational? = .zero
            for part in parts {
                let time = lifeTime.hours(
                    ExactRational(part.amount.amount), in: part.amount.currency, on: min(part.date, today))
                sum = NativeLifeTime.sum(sum, time)
            }
            return sum
        }

        private func hours(_ items: [NativePlannedItem]) -> ExactRational? {
            hours(items.compactMap { item in item.amount.map { ($0, item.date) } })
        }

        private func shares(_ rows: [NativeSubscriptionMonthCostRow]) -> [EntityID<Subscription>: Int]? {
            let values = rows.compactMap { hours([($0.amount, $0.date)]) }
            let allocated: [ExactDecimal]?
            do {
                allocated = values.count == rows.count ? try NativeOverviewShares.allocate(values, scale: 0) : nil
            } catch {
                NativeFailureLog.record("calendar cost shares", error)
                return nil
            }
            guard let percents = allocated else { return nil }
            let counts = percents.compactMap { Int($0.canonicalString) }
            guard counts.count == rows.count else { return nil }
            return Dictionary(zip(rows.map(\.id), counts)) { first, _ in first }
        }

        func calculate() throws -> NativePlannedCalendarData {
            let book = read.ledger
            let window = try FinancialDateRange(start: try month.first, end: try month.last)
            let items = try NativePlannedCalendar.items(in: book, window: window, asOf: today)
            let cost = try NativeSubscriptionMonthCost.make(
                plans: book.planning.subscriptions, month: month, reportingCurrency: currency)
            let plan = try NativeSubscriptionPlan.make(
                plans: book.planning.subscriptions, today: today, reportingCurrency: currency)
            let handled = items.filter { $0.isHandled(asOf: today) }
            let pending = items.filter { !$0.isHandled(asOf: today) }
            let summed = NativePlannedHours(
                month: hours(items), handled: hours(handled), stillToCome: hours(pending),
                costTotal: hours(cost.rows.map { ($0.amount, $0.date) }),
                forecast: hours(plan.months.flatMap(\.charges).map { ($0.amount, $0.date) }),
                costShares: shares(cost.rows))
            return .init(
                today: today, items: items,
                month: try NativePlannedCalendar.month(month, items: items, firstWeekday: firstWeekday),
                groups: try NativePlannedCalendar.groups(items),
                cost: cost, plan: plan,
                wholeMonth: try NativePlannedDay(date: try month.first, items: items),
                handledDay: try NativePlannedDay(date: today, items: handled),
                stillToComeDay: try NativePlannedDay(date: today, items: pending),
                hours: summed)
        }
    }
#endif
